#Requires -Version 5.1
<#
.SYNOPSIS
    Menghapus remap tombol (Scancode Map) sehingga kembali ke bawaan.

.DESCRIPTION
    Menghapus nilai "Scancode Map" dari
      HKLM\SYSTEM\CurrentControlSet\Control\Keyboard Layout
    dan mengembalikan perilaku tombol standar. Butuh restart Windows.
.NOTES
    Membutuhkan hak Administrator (UAC akan muncul otomatis).
#>
[CmdletBinding()]
param()

function Test-Admin {
    $principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-Admin)) {
    Write-Host 'Membutuhkan hak Administrator. Meminta izin via UAC...' -ForegroundColor Yellow
    $scriptPath = $MyInvocation.MyCommand.Path
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $scriptPath + '"'))
    try {
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList
    } catch {
        Write-Error "Gagal meminta izin Administrator: $_"
        exit 1
    }
    exit 0
}

$regPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Keyboard Layout'
$valueName = 'Scancode Map'

try {
    $existing = Get-ItemProperty -LiteralPath $regPath -Name $valueName -ErrorAction SilentlyContinue
    if (-not $existing) {
        Write-Host 'Tidak ada Scancode Map yang aktif. Tidak ada yang perlu dihapus.' -ForegroundColor Yellow
        exit 0
    }

    Remove-ItemProperty -LiteralPath $regPath -Name $valueName
    Write-Host '[OK] Scancode Map berhasil dihapus. Keyboard kembali ke perilaku bawaan.' -ForegroundColor Green

    $choice = Read-Host 'Restart Windows sekarang? (Y/N) [N]'
    if ($choice -match '^[Yy]$') {
        Restart-Computer
    } else {
        Write-Host 'OK, jangan lupa restart nanti agar perubahan aktif.'
    }
} catch {
    Write-Error "Terjadi kesalahan: $_"
    exit 1
}
