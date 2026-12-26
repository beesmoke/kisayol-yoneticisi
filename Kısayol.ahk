; ============================================================
;  Kısayol.ahk  -  QuickTextPaste yerine hazır mesaj yapıştırıcı
;  Sürüm 5 (uyku modu, renkli menü satırları, kalın ayraçlar, kısayol seçici)  -  AutoHotkey v2 gerekir
;
;  Dosyalar:
;    mesajlar.txt        -> mesajlar
;    ayarlar.ini         -> ayarlar (tepsi menüsünden değiştirilir)
;    hatalar.log         -> hata / olay günlüğü
;    yedek\              -> her kayıtta otomatik yedek
;    lib\cekirdek.ahk    -> kısayollar, menü, yapıştırma, kodlar
;    lib\arayuz.ahk      -> Mesaj Yöneticisi ve diğer pencereler
;    uyku\kapatma.py     -> Uyku modu: arka planda OCR + alarm (Python, pencere açmaz)
;
;  Win+A, Win+B ...  -> mesaj menüsü
;  Ctrl+Win+K        -> Mesaj Yöneticisi (ya da tepsi simgesine çift tıkla)
;  Ctrl+Win+N        -> Not defteri (notlar.txt)
; ============================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
SetWorkingDir A_ScriptDir

global MESAJ_DOSYASI := A_ScriptDir "\mesajlar.txt"
global AYAR_DOSYASI  := A_ScriptDir "\ayarlar.ini"
global LOG_DOSYASI   := A_ScriptDir "\hatalar.log"
global YEDEK_KLASORU := A_ScriptDir "\yedek"
global UYKU_KLASORU  := A_ScriptDir "\uyku"
global YONETICI_KISAYOL := "^#k"     ; Ctrl+Win+K  -> Mesaj Yöneticisi
global NOT_KISAYOL      := "^#n"     ; Ctrl+Win+N  -> Not defteri
global ADMIN_SIFRELER   := ["78", "25", "32"]   ; 🔒 Admin paneli şifreleri (hangisi girilirse açılır)

GloballeriKur()
OnError(HataYakala)
OnExit(CikisKontrol)
AyarYukle()

; yönetici modu istendiyse yönetici olarak yeniden başlat
if AYAR.Yonetici && !A_IsAdmin {
    try {
        Run('*RunAs "' A_AhkPath '" /restart "' A_ScriptFullPath '"')
        ExitApp
    } catch
        Log("UYARI", "Yönetici olarak başlatılamadı (izin verilmedi). Normal modda devam ediliyor.")
}

Log("BILGI", "Program başladı" (A_IsAdmin ? " (yönetici)" : ""))
; artık kullanılmayan eski dosyalar -> Geri Dönüşüm Kutusu (bir kere, varsa)
for eski in ["lib\ikili.ahk", "lib\kapali.ahk", "uyku\alarm_yangin.wav", "sayac"]
    if FileExist(A_ScriptDir "\" eski)
        try {
            FileRecycle(A_ScriptDir "\" eski)
            Log("BILGI", "Kullanılmayan dosya Geri Dönüşüm Kutusu'na taşındı: " eski)
        }
if FileExist(A_ScriptDir "\kisayol.ico")
    TraySetIcon(A_ScriptDir "\kisayol.ico")
TepsiMenusuKur()
Hotkey(YONETICI_KISAYOL, (*) => YoneticiAc())
Hotkey(NOT_KISAYOL, (*) => NotDefteriAc())
OnMessage(0x11F, MenuSecimIpucu)     ; WM_MENUSELECT -> menüde ipucu
OnMessage(0x2C, MenuOlc)             ; WM_MEASUREITEM -> renkli satır / kalın ayraç
OnMessage(0x2B, MenuCiz)             ; WM_DRAWITEM
OnMessage(0x232, CubukTasindi)       ; WM_EXITSIZEMOVE -> kısayol çubuğunun yeri kaydedilir
OnMessage(0x200, CubukIpucu)         ; WM_MOUSEMOVE   -> çubukta ipucu

DosyaYukle(false)
SetTimer(WinGKontrol, -3000)         ; Win+G oyun çubuğu çakışması
GuiOlustur()
GuncellemeSonrasiAc()                ; güncellemeden sonra yeniden başladıysa pencereyi aç
KodEnterKur()                        ; BTK / Güvenli İnternet kod kutularında Enter = sorgula
SetTimer(DosyaKontrol, 2000)
SetTimer(GecmisIndirilenleriAl, 4000)        ; Geçmiş: tarayıcının kaydettiği sohbet dosyalarını gecmis\ klasörüne al
SetTimer(() => UyeIsinma(), -4000)                  ; %isim%: ilk kullanımda gecikmesin (tarayıcıyı önceden hazırla)
SetTimer(UyeIsinma, 90000)
SetTimer(() => GuncellemeDenetle(true), -20000)             ; GitHub'da yeni sürüm var mı (açılıştan 20 sn sonra)
SetTimer(() => GuncellemeDenetle(true), 10 * 60 * 1000)     ; ve 10 dakikada bir (yeni sürüm hemen fark edilsin)
; uyku modu program her açıldığında KAPALI başlar (açık bırakılıp bilgisayar kapatılsa bile)
if AYAR.Uyku || UykuCalisiyor() {
    AYAR.Uyku := false
    AyarYaz("UykuModu", 0)
    if UykuCalisiyor()
        UykuDurdur()                 ; önceki oturumdan kalmış izleme varsa kapat
    Log("BILGI", "Uyku modu açık kalmıştı — program açılışında kapatıldı")
}
return

#Include %A_ScriptDir%\lib\cekirdek.ahk
#Include %A_ScriptDir%\lib\arayuz.ahk
#Include %A_ScriptDir%\lib\araclar.ahk
#Include %A_ScriptDir%\lib\cubuk.ahk
#Include %A_ScriptDir%\lib\btk.ahk
#Include %A_ScriptDir%\lib\guvenli.ahk
#Include %A_ScriptDir%\lib\uye.ahk
#Include %A_ScriptDir%\lib\uzanti.ahk
#Include %A_ScriptDir%\lib\sohbet.ahk
#Include %A_ScriptDir%\lib\gecmis.ahk
#Include %A_ScriptDir%\lib\oneri.ahk
#Include %A_ScriptDir%\lib\tema.ahk
#Include %A_ScriptDir%\lib\guncelle.ahk
