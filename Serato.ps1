# =========================================
# Serato launcher with proper NI service restart
# =========================================

$niProcessName = "NIHardwareService"
$seratoPath = "C:\Program Files\Serato\Serato DJ Pro\Serato DJ Pro.exe"
$delayAfterCloseSeconds = 60

function Stop-NIProcess {
    $procs = Get-Process -Name $niProcessName -ErrorAction SilentlyContinue
    if ($procs) {
        Write-Host "Stopping process '$niProcessName'..."
        $procs | Stop-Process -Force
        Start-Sleep -Seconds 2
        Write-Host "Process stopped."
    }
    else {
        Write-Host "Process '$niProcessName' is not running."
    }
}

function Get-NIService {
    Get-CimInstance Win32_Service | Where-Object {
        $_.PathName -match 'NIHardwareService\.exe'
    } | Select-Object -First 1
}

function Start-NIService {
    $svc = Get-NIService

    if (-not $svc) {
        throw "Could not find a Windows service tied to NIHardwareService.exe"
    }

    Write-Host "Found service: $($svc.Name)"
    Write-Host "Starting service '$($svc.Name)'..."

    Start-Service -Name $svc.Name -ErrorAction Stop

    $serviceCheck = Get-Service -Name $svc.Name
    $serviceCheck.WaitForStatus('Running', '00:00:30')

    Write-Host "Service '$($svc.Name)' is now running."
}

try {
    if (-not (Test-Path $seratoPath)) {
        throw "Serato executable not found at: $seratoPath"
    }

    Stop-NIProcess

    Write-Host "Launching Serato DJ..."
    $seratoProc = Start-Process -FilePath $seratoPath -PassThru

    Write-Host "Waiting for Serato DJ to close..."
    Wait-Process -Id $seratoProc.Id

    Write-Host "Serato DJ closed. Waiting $delayAfterCloseSeconds seconds..."
    Start-Sleep -Seconds $delayAfterCloseSeconds

    Start-NIService

    Write-Host "Done."
}
catch {
    Write-Host "Error: $($_.Exception.Message)"
}

Write-Host "Press Enter to exit..."
[void][System.Console]::ReadLine()