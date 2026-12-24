; ============================================================
;  gecmis.ahk  -  "Geçmiş": LiveChat'te açık sohbetin mesajlarını okuyup
;  düzenli bir metin dosyası olarak kaydeder ve Not Defteri'nde açar.
;
;  Nasıl çalışır (ELLE okuma):
;    0) ÖNCE konsolsuz yol: ⏱ sayaç kodu yüklüyse program tarayıcıya Ctrl+Alt+Shift+G gönderir,
;       sayaç kodu açık sohbeti (arşivdeki dahil) okuyup "ks_gecmis_elle_...txt" indirir,
;       program onu İndirilenler'den alıp Not Defteri'nde açar. Konsol HİÇ açılmaz.
;    Sayaç kodu yüklü değilse (dosya gelmezse) eski yol kullanılır:
;    1) livechat\gecmis_oku.js tarayıcının konsoluna yapıştırılıp çalıştırılır
;       (sayaçtaki gibi: F12 / Opera'da Ctrl+Shift+J, "allow pasting" adımı dahil)
;    2) kod açık sohbetteki mesajları okur, sonucu PANOYA koyar
;       (sola yaslı balonlar = üye, sağa yaslı = sen, ortada = sistem)
;    3) program panodan alır, gecmis\ klasörüne .txt yazar, Not Defteri'nde açar
;  OTOMATİK: ⏱ ile yüklenen sayaç kodu, açtığın sohbetlerin mesajlarını arka planda biriktirir;
;    sohbet bitince "ks_gecmis_....txt" olarak İndirilenler klasörüne kaydeder. Bu dosyalar burada
;    (GecmisIndirilenleriAl, 4 sn'de bir) düzenli metne çevrilip gecmis\ klasörüne taşınır.
;  Mesajlar hiçbir yere gönderilmez, sadece bu bilgisayarda gecmis\ klasöründe durur.
;  Menü: Kısayol Yöneticisi › Geçmiş   •   tepsi menüsü › Açık sohbeti oku
; ============================================================

GecmisKlasoru() => A_ScriptDir "\gecmis"

GecmisOku(*) {
    dosya := A_ScriptDir "\livechat\gecmis_oku.js"
    if !FileExist(dosya) {
        Bildir("Okuma kodu bulunamadı", "Şu dosya yok:`n" dosya, "hata", "Geçmiş")
        return
    }
    pencere := UyeTarayiciBul(0)
    if !pencere {
        Bildir("LiveChat bulunamadı", "Tarayıcında LiveChat'i aç ve okunacak sohbete tıkla (sohbet açık olsun), sonra tekrar dene.", "uyari", "Geçmiş")
        return
    }
    ; ---- 1. yol: konsolsuz (sayaç kodu yüklüyse) ----
    try {
        WinActivate("ahk_id " pencere)
        if WinWaitActive("ahk_id " pencere, , 3) {
            baslangic := A_Now
            Sleep(250)
            TrayTip("Açık sohbet okunuyor… (birkaç saniye)", "📜 Geçmiş")
            Send("^!+g")
            bitis := A_TickCount + 9000
            while A_TickCount < bitis {
                Sleep(400)
                if (f := GecmisElleDosyasi(baslangic)) {
                    Sleep(300)                                ; tarayıcı yazmayı bitirsin
                    try icerik := FileRead(f, "UTF-8")
                    catch
                        continue
                    if SubStr(icerik, 1, 12) != "KS_GECMIS_V1"
                        continue
                    try FileDelete(f)
                    if !InStr(icerik, "`nm`t") {
                        Bildir("Mesaj bulunamadı", "Açık sohbette okunacak mesaj bulunamadı. LiveChat'te sohbete tıklayıp (ortada mesajlar görünürken) tekrar dene.", "uyari", "Geçmiş")
                        return
                    }
                    GecmisKaydet(icerik)
                    return
                }
            }
            Log("BILGI", "Geçmiş: konsolsuz okuma sonuç vermedi (sayaç kodu yüklü değil?), konsol yöntemi deneniyor")
        }
    }
    ; ---- 2. yol (yedek): konsoldan ----
    kod := FileRead(dosya, "UTF-8")
    eskiPano := ClipboardAll()
    cikti := ""
    try {
        WinActivate("ahk_id " pencere)
        if !WinWaitActive("ahk_id " pencere, , 3)
            throw Error("Tarayıcı öne getirilemedi")
        Sleep(300)
        opera := WinGetProcessName("ahk_id " pencere) = "opera.exe"
        TrayTip("Açık sohbet okunuyor… klavyeye / fareye dokunma (birkaç saniye)", "📜 Geçmiş")
        KonsolaYapistir(kod, opera)
        ; kod eski mesajları yüklemek için birkaç saniye kaydırır, sonra sonucu panoya koyar
        bitis := A_TickCount + 15000
        while A_TickCount < bitis {
            Sleep(300)
            try {
                if SubStr(A_Clipboard, 1, 12) = "KS_GECMIS_V1" {
                    cikti := A_Clipboard
                    break
                }
            }
        }
        Send(opera ? "^+j" : "{F12}")                  ; konsolu kapat
    } catch as e {
        Log("HATA", "Geçmiş okunamadı: " e.Message)
        Bildir("Sohbet okunamadı", e.Message, "hata", "Geçmiş")
    }
    Sleep(200)
    A_Clipboard := eskiPano
    if cikti = "" {
        if !IsSet(e)
            Bildir("Sohbet okunamadı", "Konsoldan sonuç gelmedi. LiveChat'te sohbetin açık olduğundan emin ol, işlem bitene kadar klavyeye dokunma ve tekrar dene.", "uyari", "Geçmiş")
        return
    }
    GecmisKaydet(cikti)
}

; İndirilenler'de, verilen zamandan sonra oluşmuş ilk ks_gecmis_elle_*.txt
GecmisElleDosyasi(sonra) {
    dl := IndirilenlerKlasoru()
    Loop Files dl "\ks_gecmis_elle_*.txt"
        if DateDiff(A_LoopFileTimeModified, sonra, "Seconds") >= -2
            return A_LoopFileFullPath
    return ""
}

; konsolu açar, yapıştırma iznini verir, kodu yapıştırıp çalıştırır (konsol AÇIK kalır)
KonsolaYapistir(kod, opera := false) {
    Send(opera ? "^+j" : "{F12}")
    Sleep(opera ? 3500 : 2500)
    PanoyaYaz("1")
    Send("^v")
    Sleep(opera ? 900 : 600)
    for cumle in ["allow pasting", "yapıştırmaya izin ver"] {
        Send("^a{Delete}")
        Sleep(250)
        SendText(cumle)
        Send("{Enter}")
        Sleep(opera ? 1000 : 700)
    }
    Send("^a{Delete}")
    Sleep(250)
    PanoyaYaz(kod)
    Send("^v")
    Sleep(opera ? 1500 : 900)
    Send("{Enter}")
}

; panodan gelen sonucu düzenli metne çevirip gecmis\ klasörüne kaydeder
GecmisKaydet(cikti, ac := true) {
    uye := "", zaman := "", bas := "", hata := "", teshis := "", mesajlar := []
    for satir in StrSplit(StrReplace(cikti, "`r", ""), "`n") {
        p := StrSplit(satir, "`t", , 4)
        switch p[1] {
            case "uye":    uye := p.Length > 1 ? Trim(p[2]) : ""
            case "zaman":  zaman := p.Length > 1 ? p[2] : ""
            case "baslangic": bas := p.Length > 1 ? p[2] : ""
            case "hata":   hata := p.Length > 1 ? p[2] : ""
            case "teshis": teshis := p.Length > 1 ? p[2] : ""
            case "m":
                if p.Length >= 4
                    mesajlar.Push({kim: p[2], saat: p[3], yazi: StrReplace(p[4], "\n", "`n")})
        }
    }
    if !mesajlar.Length {
        Log("UYARI", "Geçmiş: mesaj bulunamadı (" hata ") " teshis)
        if !ac
            return false
        Bildir("Mesaj bulunamadı", (hata != "" ? hata : "Açık sohbette mesaj okunamadı.") (teshis != "" ? "`n`n(" teshis ")" : ""), "uyari", "Geçmiş")
        return false
    }
    uyeSay := 0, senSay := 0
    for m in mesajlar
        uyeSay += m.kim = "ÜYE", senSay += m.kim = "SEN"
    ad := uye != "" ? uye : "Üye"
    cizgi := "────────────────────────────────────────────────────────"

    s := "SOHBET GEÇMİŞİ  —  " ad "`n"
    if bas != ""
        s .= "Sohbet başı   : " bas "`n"
    s .= (bas != "" ? "Sohbet sonu   : " : "Okunma zamanı : ") (zaman != "" ? zaman : FormatTime(, "dd.MM.yyyy HH:mm:ss")) "`n"
    s .= "Mesaj sayısı  : " mesajlar.Length "   (üye: " uyeSay ", sen: " senSay ")`n"
    s .= "═══════════════════════════════════════════════════════`n`n"

    s .= "ÜYENİN YAZDIKLARI`n" cizgi "`n"
    n := 0
    for m in mesajlar {
        if m.kim != "ÜYE"
            continue
        n++
        bas := Format("{:3}) ", n) (m.saat != "" ? "[" m.saat "]  " : "")
        s .= bas GecmisGirinti(m.yazi, StrLen(bas)) "`n"
    }
    if !n
        s .= "   (üyenin mesajı yok)`n"

    s .= "`n`nTÜM KONUŞMA`n" cizgi "`n"
    for m in mesajlar {
        kim := m.kim = "ÜYE" ? ad : m.kim = "SEN" ? "Sen" : "Sistem"
        if StrLen(kim) > 14
            kim := SubStr(kim, 1, 13) "…"
        bas := (m.saat != "" ? "[" m.saat "] " : "        ") Format("{:-15}", kim) ": "
        s .= bas GecmisGirinti(m.yazi, StrLen(bas)) "`n"
    }
    s .= "`n" cizgi "`nKısayol programı › Geçmiş ile okundu. Bu dosya sadece bu bilgisayarda (gecmis klasörü) durur.`n"

    DirCreate(GecmisKlasoru())
    temizAd := Trim(RegExReplace(ad, '[\\/:*?"<>|\r\n\t]', "_"))
    f := GecmisKlasoru() "\" FormatTime(, "yyyy-MM-dd_HH-mm-ss") "_" SubStr(temizAd, 1, 40) ".txt"
    try {
        d := FileOpen(f, "w", "UTF-8")
        d.Write(StrReplace(s, "`n", "`r`n"))
        d.Close()
    } catch as e {
        Log("HATA", "Geçmiş kaydedilemedi: " e.Message)
        if ac
            Bildir("Kaydedilemedi", e.Message, "hata", "Geçmiş")
        return false
    }
    Log("BILGI", "Geçmiş kaydedildi" (ac ? "" : " (otomatik)") ": " ad " (" mesajlar.Length " mesaj) -> " f)
    try GecmisMenuYenile()
    if ac
        Run('notepad.exe "' f '"')
    return true
}

; ---------- otomatik: İndirilenler'e düşen ks_gecmis_*.txt dosyalarını gecmis\ klasörüne al ----------
GecmisIndirilenleriAl() {
    dl := IndirilenlerKlasoru()
    if !DirExist(dl)
        return
    Loop Files dl "\ks_gecmis_*.txt" {
        f := A_LoopFileFullPath
        ; elle okunan dosyayı GecmisOku kendisi alıp Not Defteri'nde açar; 30 sn içinde ona dokunma
        if InStr(A_LoopFileName, "ks_gecmis_elle_") = 1 && DateDiff(A_Now, A_LoopFileTimeModified, "Seconds") < 30
            continue
        try icerik := FileRead(f, "UTF-8")
        catch
            continue                                      ; tarayıcı hâlâ yazıyor olabilir, sonraki turda
        if SubStr(icerik, 1, 12) != "KS_GECMIS_V1"
            continue
        if GecmisKaydet(icerik, false) || !InStr(icerik, "`nm`t")
            try FileDelete(f)                             ; içeriği gecmis\ klasörüne yazıldı (ya da boş): geçici dosya silinir
    }
}

; Windows'un İndirilenler klasörü (kullanıcı başka yere taşımış olsa da)
IndirilenlerKlasoru() {
    static yol := ""
    if yol != ""
        return yol
    try {
        guid := Buffer(16)
        DllCall("ole32\CLSIDFromString", "Str", "{374DE290-123F-4565-9164-39C4925E467B}", "Ptr", guid)
        if !DllCall("shell32\SHGetKnownFolderPath", "Ptr", guid, "UInt", 0, "Ptr", 0, "Ptr*", &p := 0) {
            yol := StrGet(p, "UTF-16")
            DllCall("ole32\CoTaskMemFree", "Ptr", p)
        }
    }
    if yol = ""
        yol := EnvGet("USERPROFILE") "\Downloads"
    return yol
}

; çok satırlı mesajın alt satırlarını hizalar
GecmisGirinti(yazi, bosluk) {
    satirlar := StrSplit(yazi, "`n"), s := ""
    for i, t in satirlar
        s .= (i = 1 ? "" : "`n" Format("{:" bosluk "}", "")) t
    return s
}

; Kısayol Yöneticisi › Geçmiş menüsü: oku + klasör + son kayıtlar
GecmisMenuYenile() {
    global mbGecmis
    if !IsSet(mbGecmis) || !IsObject(mbGecmis)
        return
    m := mbGecmis
    m.Delete()
    m.Add("📥  Açık sohbeti oku ve Not Defteri'nde aç  (henüz tamamlanmadı)", GecmisOku)
    m.Add("📂  Geçmiş klasörünü aç", (*) => (DirCreate(GecmisKlasoru()), Run('explorer.exe "' GecmisKlasoru() '"')))
    liste := ""
    if DirExist(GecmisKlasoru())
        Loop Files GecmisKlasoru() "\*.txt"
            liste .= A_LoopFileTimeModified "`t" A_LoopFileName "`n"
    if liste = ""
        return
    m.Add()
    for satir in StrSplit(Sort(Trim(liste, "`n"), "R"), "`n") {
        if A_Index > 12
            break
        ad := StrSplit(satir, "`t")[2]
        ; 2026-12-22_14-05-33_Ahmet.txt  ->  22.12 14:05  Ahmet
        gorunen := RegExMatch(ad, "^(\d{4})-(\d\d)-(\d\d)_(\d\d)-(\d\d)-\d\d_(.*)\.txt$", &r) ? r[3] "." r[2] "  " r[4] ":" r[5] "   " r[6] : ad
        m.Add(gorunen, GecmisDosyaAc.Bind(GecmisKlasoru() "\" ad))
    }
}

GecmisDosyaAc(f, *) {
    if FileExist(f)
        Run('notepad.exe "' f '"')
}
