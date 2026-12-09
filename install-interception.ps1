#Requires -Version 5.1
<#
.SYNOPSIS
    Memasang driver Interception agar AutoHotInterception bisa memblokir tombol per-keyboard.

.DESCRIPTION
    Menjalankan interception\install-interception.exe /install dengan hak Administrator.
    Membutuhkan restart Windows agar driver aktif.
    Untuk mencopot: jalankan uninstall-interception.ps1 lalu restart.
#>
[CmdletBinding()]
param(
    [switch]$SkipRestartPrompt
)

function Test-Admin {
    $principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-Admin)) {
    Write-Host 'Membutuhkan hak Administrator. Meminta izin via UAC...' -ForegroundColor Yellow
    $scriptPath = $MyInvocation.MyCommand.Path
    $argList = @('-NoExit', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $scriptPath)
    if ($SkipRestartPrompt) { $argList += '-SkipRestartPrompt' }
    try {
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList
    } catch {
        Write-Error "Gagal meminta izin Administrator: $_"
        exit 1
    }
    exit 0
}

$logPath = Join-Path $env:TEMP 'install-interception.log'
Start-Transcript -Path $logPath -Force | Out-Null

try {
    $exe = Join-Path $PSScriptRoot 'interception\install-interception.exe'
    Write-Host "Installer : $exe"
    Write-Host "Log       : $logPath"
    Write-Host ''

    if (-not (Test-Path $exe)) {
        throw "File tidak ditemukan: $exe"
    }

    Write-Host 'Memasang driver Interception...' -ForegroundColor Cyan
    $output = & $exe /install 2>&1
    $code = $LASTEXITCODE
    $output | ForEach-Object { Write-Host $_ }

    Write-Host ''
    Write-Host "Exit code : $code"
    $kbSys = Test-Path 'C:\Windows\System32\drivers\keyboard.sys'
    $msSys = Test-Path 'C:\Windows\System32\drivers\mouse.sys'
    $upper = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4D36E96B-E325-11CE-BFC1-08002BE10318}' -Name UpperFilters -ErrorAction SilentlyContinue).UpperFilters -join ', '
    Write-Host "keyboard.sys : $kbSys"
    Write-Host "mouse.sys    : $msSys"
    Write-Host "UpperFilters : $upper"

    Write-Host ''
    if ($code -eq 0 -and $kbSys) {
        Write-Host '[OK] Driver Interception berhasil dipasang.' -ForegroundColor Green
        Write-Host '     Restart Windows agar driver aktif dan blokir khusus keyboard eksternal mulai bekerja.' -ForegroundColor Yellow
        Write-Host '     Untuk mencopot (misal jika bentrok anti-cheat): jalankan uninstall-interception.ps1 lalu restart.' -ForegroundColor Cyan
    } else {
        Write-Warning "Pemasangan mungkin belum berhasil (ExitCode=$code, keyboard.sys=$kbSys). Lihat output di atas."
    }
} catch {
    Write-Host "ERROR: $_" -ForegroundColor Red
} finally {
    Stop-Transcript | Out-Null
}

if (-not $SkipRestartPrompt) {
    Write-Host ''
    $choice = Read-Host 'Restart Windows sekarang? (Y/N) [N]'
    if ($choice -match '^[Yy]$') {
        Restart-Computer
    } else {
        Write-Host 'OK, silakan restart Windows nanti agar driver Interception aktif.'
    }
} else {
    Start-Sleep -Seconds 3
}
