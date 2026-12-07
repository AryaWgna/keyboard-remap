#Requires -Version 5.1
<#
.SYNOPSIS
    Memetakan tombol Ctrl Kanan (Right Ctrl) agar bertindak sebagai Ctrl Kiri (Left Ctrl).

.DESCRIPTION
    Script ini menambahkan nilai biner "Scancode Map" pada registry:
      HKLM\SYSTEM\CurrentControlSet\Control\Keyboard Layout
    sehingga tombol Ctrl kanan mengirim scan code Ctrl kiri (1D).
    Efek aktif setelah restart Windows dan berlaku untuk semua keyboard
    (bawaan laptop maupun eksternal).

    Untuk membatalkan, jalankan remove-remap.ps1.
.NOTES
    Membutuhkan hak Administrator (UAC akan muncul otomatis).
#>
[CmdletBinding()]
param(
    [switch]$SkipRestartPrompt
)

function Test-Admin {
    $principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Self-elevate ke Administrator bila belum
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

# ------------------------------------------------------------------
# Data Scancode Map
#   Header          : 00 00 00 00 00 00 00 00
#   Jumlah map + 1  : 02 00 00 00
#   Entri (To,From) : 1D 00 1D E0  => To=LeftCtrl(1D), From=RightCtrl(E0 1D)
#   Terminator      : 00 00 00 00
# ------------------------------------------------------------------
$data = [byte[]](
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x02, 0x00, 0x00, 0x00,
    0x1D, 0x00, 0x1D, 0xE0,
    0x00, 0x00, 0x00, 0x00
)

$regPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Keyboard Layout'
$valueName = 'Scancode Map'

try {
    $existing = Get-ItemProperty -LiteralPath $regPath -Name $valueName -ErrorAction SilentlyContinue
    if ($existing) {
        Write-Warning 'Nilai Scancode Map sudah ada di registry dan akan ditimpa.'
    }

    New-ItemProperty -LiteralPath $regPath -Name $valueName -PropertyType Binary -Value $data -Force | Out-Null

    # Verifikasi tulis-baca
    $verify = (Get-ItemProperty -LiteralPath $regPath -Name $valueName).$valueName
    $hex = ($verify | ForEach-Object { $_.ToString('X2') }) -join ' '

    $expected = '00 00 00 00 00 00 00 00 02 00 00 00 1D 00 1D E0 00 00 00 00'
    if ($hex -eq $expected) {
        Write-Host ''
        Write-Host '[OK] Remap berhasil diterapkan dan terverifikasi.' -ForegroundColor Green
        Write-Host "      Scancode Map = $hex"
    } else {
        Write-Warning "Data tidak sesuai ekspektasi. Terbaca: $hex"
    }

    Write-Host ''
    Write-Host 'Catatan:' -ForegroundColor Cyan
    Write-Host '  - Restart Windows agar remap aktif.'
    Write-Host '  - Berlaku untuk semua keyboard (internal dan eksternal).'
    Write-Host '  - Tombol Ctrl kanan kini sepenuhnya menjadi Ctrl kiri.'
    Write-Host '  - Untuk membatalkan: jalankan remove-remap.ps1 lalu restart.'
    Write-Host ''

    if ($SkipRestartPrompt) {
        Write-Host 'Mode non-interaktif: tidak restart otomatis. Restart manual diperlukan agar aktif.'
    } else {
        $choice = Read-Host 'Restart Windows sekarang? (Y/N) [N]'
        if ($choice -match '^[Yy]$') {
            Restart-Computer
        } else {
            Write-Host 'OK, jangan lupa restart nanti agar perubahan aktif.'
        }
    }
} catch {
    Write-Error "Terjadi kesalahan: $_"
    exit 1
}
