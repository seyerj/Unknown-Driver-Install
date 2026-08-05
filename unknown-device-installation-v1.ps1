# ======================================================================
# Josh Seyer 
# 05/11/2026
# OJD
# Install missing drivers for Unknown Devices using pnputil
# Logs errors and prints summary of successful installs
# ======================================================================

# Path to driver root folder
$DriverFolder = "C:\drivers"

# Log file
$LogFile = "$env:ProgramData\UnknownDeviceDriverInstall.log"

# Create log file if missing
if (-not (Test-Path $LogFile)) {
    New-Item -ItemType File -Path $LogFile | Out-Null
}

function Log-Error {
    param([string]$Message)
    $Timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    "$Timestamp `t $Message" | Out-File -FilePath $LogFile -Append
}

Write-Host "Scanning for Unknown Devices..."

# Get Unknown Devices
$UnknownDevices = Get-PnpDevice -Status Error, Unknown | Where-Object { $_.Problem -eq 28 }

if ($UnknownDevices.Count -eq 0) {
    Write-Host "No unknown devices found!"
    return
}

Write-Host "Found $($UnknownDevices.Count) unknown devices."
Write-Host "Attempting driver installation from $DriverFolder ..."
Write-Host ""

$SuccessList = @()

foreach ($Device in $UnknownDevices) {
    Write-Host "Processing: $($Device.FriendlyName) - Instance ID: $($Device.InstanceId)"

    try {
        # Attempt driver injection with pnputil
        $cmd = "pnputil /add-driver `"$DriverFolder\*.inf`" /subdirs /install"
        $result = cmd.exe /c $cmd

        if ($result -match "Driver package added" -or $result -match "published") {
            Write-Host "  -> Driver installed successfully!" -ForegroundColor Green
            $SuccessList += $Device.FriendlyName
        }
        else {
            throw "Driver installation failed or no matching driver found."
        }
    }
    catch {
        $ErrorMsg = "Failed to install driver for $($Device.FriendlyName) ($($Device.InstanceId)): $($_.Exception.Message)"
        Write-Host "  -> $ErrorMsg" -ForegroundColor Red
        Log-Error $ErrorMsg
    }

    Write-Host ""
}

# Summary
Write-Host "==================== Summary ====================" -ForegroundColor Cyan
if ($SuccessList.Count -gt 0) {
    Write-Host "Drivers installed for:"
    $SuccessList | ForEach-Object { Write-Host " - $_" }
} else {
    Write-Host "No drivers were successfully installed."
}
Write-Host "Error log saved to: $LogFile"
Write-Host "================================================="
