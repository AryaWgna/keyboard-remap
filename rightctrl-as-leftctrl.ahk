#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent
#Include Lib\AutoHotInterception.ahk
; Right Ctrl -> Left Ctrl (untuk Roblox & laptop)
; + Workaround keyboard eksternal:
;   - Blokir '[' (sc01A) KHUSUS di keyboard eksternal via AutoHotInterception
;     (tombol '[' di keyboard laptop tetap normal setelah Interception aktif & restart)
;   - Blokir Volume_Mute yang ikut terpicu saat menekan Left Ctrl
;   - Remap/blokir Browser_Back yang terpicu oleh Right Ctrl
;   - Remap Browser_Search (Fn+F5 eksternal) -> Volume_Down
; Di-run otomatis via Startup folder

; =============================================================================
; 1. Blokir tombol '[' (sc01A) khusus keyboard eksternal via AutoHotInterception
; =============================================================================
; Daftar VID/PID receiver keyboard eksternal 2.4G yang tombol '['-nya diblokir:
;   - 0x32C2 / 0x0012 (2.4G Wireless Receiver)
;   - 0x062A / 0x4101 (2.4G Keyboard Mouse)
externalKeyboards := [
    { vid: 0x32C2, pid: 0x0012 },
    { vid: 0x062A, pid: 0x4101 }
]

ahiActive := false
blockedExternalCount := 0

try {
    AHI := AutoHotInterception()
    devices := AHI.GetDeviceList()
    if (devices.Count > 0) {
        ahiActive := true
        for id, dev in devices {
            if (dev.IsMouse) {
                continue
            }
            for target in externalKeyboards {
                if (dev.VID == target.vid && dev.PID == target.pid) {
                    ; Scan code 0x1A = tombol '[' / '{'
                    ; block := true memblokir langsung di driver khusus keyboard ini saja
                    AHI.SubscribeKey(id, 0x1A, true, BlockExternalBracket)
                    blockedExternalCount += 1
                    break
                }
            }
        }
    }
} catch {
    ahiActive := false
}

if (ahiActive) {
    A_IconTip := "Keyboard Remap (Interception aktif - '[' diblokir khusus " blockedExternalCount " device eksternal)"
} else {
    A_IconTip := "Keyboard Remap (Interception belum aktif - blokir '[' global sementara)"
}

BlockExternalBracket(state) {
    ; Sengaja kosong: sinyal tombol '[' dari keyboard eksternal dibuang
}

; Fallback otomatis: selama driver Interception belum aktif (belum restart / di-uninstall),
; blokir '[' secara global agar tidak spam
#HotIf !ahiActive
$*sc01A::return
$*sc01A Up::return
#HotIf

; Shortcut pengganti untuk mengetik '[' dan '{' (tetap tersedia kapan saja)
^!]::SendText("[")
^!+]::SendText("{")

; =============================================================================
; 2. Remap Right Ctrl -> Left Ctrl (keyboard laptop & eksternal)
; =============================================================================
RCtrl::LCtrl

; =============================================================================
; 3. Workaround Right Ctrl eksternal yang memicu Browser_Back (Previous)
; =============================================================================
; Jika RCtrl fisik juga sedang ditekan, cukup blokir Browser_Back agar tidak memutus tahanan LCtrl
#HotIf GetKeyState("RCtrl", "P")
*Browser_Back::return
*Browser_Back Up::return
#HotIf

; Jika Right Ctrl eksternal mengirim Browser_Back, jadikan sebagai Left Ctrl
Browser_Back::LCtrl

; =============================================================================
; 4. Workaround Left Ctrl eksternal yang ikut memicu Volume_Mute
; =============================================================================
; Menangani baik kasus Volume_Mute tiba sesudah maupun sedikit sebelum LCtrl
lastLCtrlTime := 0
pendingMute := false

$~*LCtrl:: {
    global lastLCtrlTime, pendingMute
    lastLCtrlTime := A_TickCount
    if (pendingMute) {
        pendingMute := false
        SetTimer(SendRealMute, 0)
    }
}

$~*LCtrl Up:: {
    global lastLCtrlTime
    lastLCtrlTime := A_TickCount
}

$*Volume_Mute:: {
    global lastLCtrlTime, pendingMute
    ; Jika LCtrl sedang ditekan atau baru saja dilepas (< 150ms), blokir Mute
    if (GetKeyState("LCtrl", "P") || (A_TickCount - lastLCtrlTime) < 150) {
        return
    }
    ; Tunda 70ms untuk jaga-jaga jika sinyal Volume_Mute tiba lebih dulu dari LCtrl
    pendingMute := true
    SetTimer(SendRealMute, -70)
}

SendRealMute() {
    global lastLCtrlTime, pendingMute
    if (!pendingMute) {
        return
    }
    pendingMute := false
    if (GetKeyState("LCtrl", "P") || (A_TickCount - lastLCtrlTime) < 150) {
        return
    }
    Send("{Volume_Mute}")
}

; =============================================================================
; 5. Remap Fn+F5 eksternal (mengirim Browser_Search / VK 0xAA) -> Volume_Down
; =============================================================================
Browser_Search::Volume_Down
