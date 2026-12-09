#Requires -Version 5.1
<#
.SYNOPSIS
    Mencopot driver Interception dari Windows.

.DESCRIPTION
    Menjalankan interception\install-interception.exe /uninstall dengan hak Administrator.
    Berguna jika suatu saat driver Interception bentrok dengan anti-cheat game (misal Roblox/Valorant).
    Membutuhkan restart Windows agar driver benar-benar terhapus dari memori.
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
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $scriptPath + '"'))
    if ($SkipRestartPrompt) { $argList += '-SkipRestartPrompt' }
    try {
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList
    } catch {
        Write-Error "Gagal meminta izin Administrator: $_"
        exit 1
    }
    exit 0
}

$exe = Join-Path $PSScriptRoot 'interception\install-interception.exe'
if (-not (Test-Path $exe)) {
    Write-Error "File tidak ditemukan: $exe"
    exit 1
}

Write-Host 'Mencopot driver Interception...' -ForegroundColor Cyan
& $exe /uninstall
$code = $LASTEXITCODE

Write-Host ''
if ($code -eq 0) {
    Write-Host '[OK] Driver Interception berhasil dicopot.' -ForegroundColor Green
    Write-Host '     Restart Windows agar perubahan berlaku sepenuhnya.' -ForegroundColor Yellow
} else {
    Write-Warning "install-interception.exe selesai dengan kode keluar $code."
}

if (-not $SkipRestartPrompt) {
    Write-Host ''
    $choice = Read-Host 'Restart Windows sekarang? (Y/N) [N]'
    if ($choice -match '^[Yy]$') {
        Restart-Computer
    } else {
        Write-Host 'OK, jangan lupa restart Windows agar driver bersih dari memori.'
        Read-Host 'Tekan Enter untuk menutup jendela ini'
    }
}
