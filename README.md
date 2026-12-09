# Keyboard Remap - Right Ctrl -> Left Ctrl

Karena tombol **Ctrl kiri** di keyboard laptop tidak berfungsi, proyek ini
memetakan tombol **Ctrl kanan** agar bertindak persis seperti Ctrl kiri.

## ✔ Solusi yang Sedang Aktif: AutoHotkey v2

Remap saat ini dilakukan lewat script **AutoHotkey v2** (tidak menyentuh registry):

- File script: `rightctrl-as-leftctrl.ahk`
- Fungsi utama:
  - `RCtrl::LCtrl` (remap Ctrl kanan → Ctrl kiri)
  - Blokir tombol `[` (`sc01A`) **khusus keyboard eksternal** lewat **Interception + AutoHotInterception** (tombol `[` di laptop tetap normal setelah driver Interception dipasang & restart; sebelum restart otomatis fallback ke blokir global + shortcut `Ctrl+Alt+]` untuk `[` dan `Ctrl+Alt+Shift+]` untuk `{`)
  - Blokir `Volume_Mute` yang ikut terpicu saat tekan `LCtrl` di keyboard eksternal
  - Remap/blokir `Browser_Back` yang terpicu oleh `RCtrl` di keyboard eksternal
  - Remap `Browser_Search` (`Fn+F5` keyboard eksternal) menjadi `Volume_Down`
- Berjalan otomatis saat login (shortcut di folder Startup Windows)
- Tidak perlu restart, tidak butuh admin, mudah dihentikan
- Ikon hijau "H" muncul di system tray saat aktif

### Mengapa beralih ke AutoHotkey?
Remap registry bekerja di level driver, tetapi beberapa game (contoh: **Roblox**)
membaca tombol spesifik (`LeftControl` vs `RightControl`) lewat raw input,
sehingga remap registry kadang tidak mempan di dalam game. AutoHotkey
menyuntikkan keystroke **Left Control** langsung ke aplikasi, sehingga Roblox
mengenalnya sebagai Left Control.

### Cara pakai
1. Pastikan AutoHotkey v2 terpasang (sudah diinstall via winget: 2.0.33).
2. Klik ganda `rightctrl-as-leftctrl.ahk` untuk menjalankan manual.
3. Untuk auto-start: shortcut sudah dibuat otomatis di folder Startup, jadi
   saat Windows login, script langsung aktif.
4. Untuk berhenti: klik kanan ikon "H" di tray → **Exit**.

## 🔄 Alternatif: Remap via Registry (tanpa software)

Jika suatu saat ingin kembali ke metode registry (berlaku di level driver,
termasuk login screen & UAC), script berikut sudah tersedia:

### Terapkan
1. Klik kanan `apply-remap.ps1` → **Run with PowerShell**.
2. Setuju UAC.
3. Restart Windows.

### Batalkan
1. Klik kanan `remove-remap.ps1` → **Run with PowerShell**.
2. Setuju UAC.
3. Restart Windows.

> ⚠️ JANGAN menjalankan remap registry dan AutoHotkey bersamaan —
> hasilnya bisa konflik/duplikasi. Saat ini statusnya: remap registry **sudah
> dihapus**, AutoHotkey yang aktif.

## Verifikasi

### Di Windows (harus berfungsi)
- Notepad: blok teks → tekan **Ctrl kanan + C** (copy), **Ctrl kanan + V** (paste).
- **Ctrl kanan + Shift + Esc** → membuka Task Manager.

### Di Roblox
- Masuk game, tes jongkok (crouch) pakai **Ctrl kanan**.
- Kalau game-nya punya menu settings/keybinds, bisa juga ganti binding jongkok
  ke **Ctrl kanan** langsung dari dalam game.

## Detail Teknis

### AutoHotkey
```ahk
RCtrl::LCtrl
```

### Registry Scancode Map (REG_BINARY)
```
00 00 00 00 00 00 00 00   ; header (version, flags)
02 00 00 00                ; jumlah entri + 1 = 2
1D 00 1D E0                ; To=Left Ctrl(1D), From=Right Ctrl(E0 1D)
00 00 00 00                ; terminator
```

Keterangan scan code:
- Left Ctrl = `1D`
- Right Ctrl = `E0 1D` (extended, ada prefiks `E0`)

## Catatan & Batasan
- AHK berlaku global untuk semua aplikasi, termasuk game (asalkan bukan game
  dengan anti-cheat yang memblokir simulasi input).
- Remap registry berlaku untuk **semua keyboard** (internal + eksternal) dan
  butuh restart + admin.
- Jika game tidak merespons sama sekali walau AHK aktif, kemungkinan game
  menahan (blocking) input sintetis; solusinya rebind binding game ke tombol
  lain, atau pakai keyboard eksternal.

## 🔌 Blokir Per-Keyboard (Interception + AutoHotInterception)

Agar tombol `[` yang sering kepencet sendiri hanya dimatikan di **keyboard eksternal** (tombol `[` di keyboard laptop tetap normal), project ini menggunakan **Interception** + **AutoHotInterception v2**.

### Pasang Driver Interception
1. Klik kanan `install-interception.ps1` → **Run with PowerShell** (atau jalankan dari terminal).
2. Setuju prompt UAC (Administrator).
3. **Restart Windows** agar driver aktif.
4. Setelah login, arahkan kursor ke ikon hijau **"H"** di tray — tooltip akan menampilkan `Interception aktif`.

### Copot Driver Interception (jika bentrok anti-cheat)
> ⚠️ Driver `interception.sys` berjalan di level kernel dan dapat diblokir oleh anti-cheat game tertentu (misalnya Roblox Hyperion / Valorant Vanguard).

1. Klik kanan `uninstall-interception.ps1` → **Run with PowerShell**.
2. Setuju UAC, lalu **Restart Windows**.
3. Setelah dicopot, `rightctrl-as-leftctrl.ahk` tetap berjalan normal (otomatis fallback ke blokir `[` global).

## Struktur Folder
| File | Fungsi |
|---|---|
| `rightctrl-as-leftctrl.ahk` | Script AutoHotkey aktif (RCtrl -> LCtrl + workaround eksternal + AHI) |
| `Lib/` | Library AutoHotInterception v2 (`AutoHotInterception.ahk`, `CLR.ahk`, DLL) |
| `interception/` | Installer resmi `install-interception.exe` |
| `install-interception.ps1` | Script pasang driver Interception (butuh admin + restart) |
| `uninstall-interception.ps1` | Script copot driver Interception (butuh admin + restart) |
| `Monitor.ahk` | Tool bawaan AHI v2 untuk mengecek VID/PID keyboard |
| `apply-remap.ps1` | (Alternatif) Menerapkan remap via registry |
| `remove-remap.ps1` | Menghapus remap registry, kembali ke bawaan |
| `README.md` | Dokumentasi ini |
