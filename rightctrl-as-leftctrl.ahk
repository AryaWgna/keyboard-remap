#Requires AutoHotkey v2.0
#SingleInstance Force
; Right Ctrl -> Left Ctrl (untuk Roblox & laptop)
; + Workaround keyboard eksternal:
;   - Blokir Volume_Mute yang ikut terpicu saat menekan Left Ctrl
;   - Remap/blokir Browser_Back yang terpicu oleh Right Ctrl
; Di-run otomatis via Startup folder

; 1. Remap Right Ctrl -> Left Ctrl (keyboard laptop & eksternal)
RCtrl::LCtrl

; 2. Workaround Right Ctrl eksternal yang memicu Browser_Back (Previous)
; Jika RCtrl fisik juga sedang ditekan, cukup blokir Browser_Back agar tidak memutus tahanan LCtrl
#HotIf GetKeyState("RCtrl", "P")
*Browser_Back::return
*Browser_Back Up::return
#HotIf

; Jika Right Ctrl eksternal mengirim Browser_Back, jadikan sebagai Left Ctrl
Browser_Back::LCtrl

; 3. Workaround Left Ctrl eksternal yang ikut memicu Volume_Mute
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
