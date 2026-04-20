# =========================
# RUN AS ADMIN
# =========================
if (-not ([Security.Principal.WindowsPrincipal] 
[Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {

    Write-Host "Run as Administrator!" -ForegroundColor Red
    Pause
    exit
}

Clear-Host
Write-Host "Applying FULL TWEAK..." -ForegroundColor Cyan

# =========================
# CORE
# =========================
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" /v "DebugPollInterval" /t REG_DWORD /d 1000 /f

# =========================
# csrss tweak (เสี่ยง)
# =========================
$csrss = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\csrss.exe\PerfOptions"
New-Item -Path $csrss -Force | Out-Null

New-ItemProperty -Path $csrss -Name "CpuPriorityClass" -Value 4 -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path $csrss -Name "IoPriority" -Value 3 -PropertyType DWord -Force | Out-Null

# =========================
# DRIVER PRIORITY
# =========================
$drivers = @(
"HKLM:\SYSTEM\CurrentControlSet\Services\usbxhci\Parameters",
"HKLM:\SYSTEM\CurrentControlSet\Services\USBHUB3\Parameters",
"HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\Parameters",
"HKLM:\SYSTEM\CurrentControlSet\Services\NDIS\Parameters",
"HKLM:\SYSTEM\CurrentControlSet\Services\DXGKrnl\Parameters"
)

foreach ($d in $drivers) {
    New-Item -Path $d -Force | Out-Null
    $value = if ($d -like "*DXGKrnl*") { 15 } else { 31 }
    New-ItemProperty -Path $d -Name "ThreadPriority" -Value $value -PropertyType DWord -Force | Out-Null
}

# =========================
# USB / DEVICE POWER OFF
# =========================
Write-Host "Tweaking devices..." -ForegroundColor Yellow

$devices = Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Enum" -Recurse -ErrorAction SilentlyContinue

foreach ($dev in $devices) {
    $path = "$($dev.PSPath)\Device Parameters"

    New-Item -Path $path -Force | Out-Null

    New-ItemProperty -Path $path -Name "EnhancedPowerManagementEnabled" -Value 0 -PropertyType DWord -Force -ErrorAction SilentlyContinue | Out-Null
    New-ItemProperty -Path $path -Name "AllowIdleIrpInD3" -Value 0 -PropertyType DWord -Force -ErrorAction SilentlyContinue | Out-Null
    New-ItemProperty -Path $path -Name "SelectiveSuspendEnabled" -Value 0 -PropertyType DWord -Force -ErrorAction SilentlyContinue | Out-Null
    New-ItemProperty -Path $path -Name "SelectiveSuspendOn" -Value 0 -PropertyType DWord -Force -ErrorAction SilentlyContinue | Out-Null

    $wdf = "$path\WDF"
    New-Item -Path $wdf -Force -ErrorAction SilentlyContinue | Out-Null
    New-ItemProperty -Path $wdf -Name "IdleInWorkingState" -Value 0 -PropertyType DWord -Force -ErrorAction SilentlyContinue | Out-Null
}

# =========================
# GPU LOW LATENCY (NVIDIA)
# =========================
$gpu = "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0000"
New-Item -Path $gpu -Force | Out-Null

$gpuTweaks = @{
    "D3PCLatency" = 1
    "F1TransitionLatency" = 1
    "LOWLATENCY" = 1
    "Node3DLowLatency" = 1
    "PciLatencyTimerControl" = 20
    "VRDirectFlipDPCDelayUs" = 1
    "VRDirectFlipTimingMarginUs" = 1
    "vrrCursorMarginUs" = 1
    "vrrDeflickerMarginUs" = 1
}

foreach ($k in $gpuTweaks.Keys) {
    New-ItemProperty -Path $gpu -Name $k -Value $gpuTweaks[$k] -PropertyType DWord -Force | Out-Null
}

# =========================
# DONE
# =========================
Write-Host ""
Write-Host "DONE! Restart your PC." -ForegroundColor Green
Pause