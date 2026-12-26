; ============================================================
;  uye.ahk  -  %isim% kodu: LiveChat sayfasından üyenin adını okur
;
;  Mesajda  %isim% Bey, merhabalar, hoş geldiniz.  yazarsan yapıştırma anında
;  %isim% yerine açık sohbetteki üyenin sohbete bağlanırken yazdığı ad gelir.
;
;  Nasıl okur: Windows UI Automation (ekran okuyucuların kullandığı yol) ile
;  tarayıcıdaki LiveChat sayfasında sağdaki "Details" bölümünün ilk
;  privacy-masker kutusundaki (Name) yazıyı alır. Eklenti / OCR gerekmez.
;
;  Sayfa yapısı (F12):  data-testid="details-container" ... div.privacy-masker
;                         > div > div > span(etiket) + span(ad)
;  Araçlar › "Üye adını okumayı dene" ile test edilir; bulamazsa sayfanın
;  yapısını uye_isim_test.txt dosyasına yazar.
; ============================================================

; UI Automation sabitleri: ClassName özelliği = 30012, Text kontrol tipi = 50020

UiaNesnesi() {
    static uia := ""
    if !IsObject(uia)
        uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
    return uia
}

; ---- küçük COM yardımcıları (IUIAutomationElement) ----
UiaAd(el) {
    try {
        ComCall(23, el, "ptr*", &b := 0)            ; get_CurrentName
        s := StrGet(b), DllCall("oleaut32\SysFreeString", "ptr", b)
        return s
    }
    return ""
}
UiaSinif(el) {
    try {
        ComCall(30, el, "ptr*", &b := 0)            ; get_CurrentClassName
        s := StrGet(b), DllCall("oleaut32\SysFreeString", "ptr", b)
        return s
    }
    return ""
}
UiaTip(el) {
    try {
        ComCall(21, el, "int*", &t := 0)            ; get_CurrentControlType
        return t
    }
    return 0
}
UiaKutu(el) {
    r := Buffer(16, 0)
    try ComCall(43, el, "ptr", r)                   ; get_CurrentBoundingRectangle
    return {x: NumGet(r, 0, "int"), y: NumGet(r, 4, "int"), r: NumGet(r, 8, "int"), b: NumGet(r, 12, "int")}
}
UiaSal(p) {
    if p
        ObjRelease(p)
}

; sınıf adı (ClassName) eşit olan tüm alt öğeler -> [ptr, ...]  (çağıran serbest bırakır)
UiaSinifIleBul(kok, sinif) {
    uia := UiaNesnesi(), sonuc := []
    v := Buffer(24, 0)                              ; VARIANT (VT_BSTR)
    bstr := DllCall("oleaut32\SysAllocString", "wstr", sinif, "ptr")
    NumPut("ushort", 8, v, 0), NumPut("ptr", bstr, v, 8)
    try {
        ComCall(23, uia, "int", 30012, "ptr", v, "ptr*", &kosul := 0)   ; CreatePropertyCondition
        ComCall(6, kok, "int", 4, "ptr", kosul, "ptr*", &dizi := 0)               ; FindAll(Descendants)
        if dizi {
            ComCall(3, dizi, "int*", &n := 0)
            loop n {
                ComCall(4, dizi, "int", A_Index - 1, "ptr*", &e := 0)
                sonuc.Push(e)
            }
            ObjRelease(dizi)
        }
        UiaSal(kosul)
    }
    DllCall("oleaut32\SysFreeString", "ptr", bstr)
    return sonuc
}

; bir öğenin altındaki tüm yazılar (Name dolu olanlar), sırayla
UiaYazilar(el) {
    uia := UiaNesnesi(), liste := []
    try {
        ComCall(21, uia, "ptr*", &kosul := 0)                    ; CreateTrueCondition
        ComCall(6, el, "int", 4, "ptr", kosul, "ptr*", &dizi := 0)
        if dizi {
            ComCall(3, dizi, "int*", &n := 0)
            loop n {
                ComCall(4, dizi, "int", A_Index - 1, "ptr*", &e := 0)
                if UiaTip(e) = 50020 && (s := Trim(UiaAd(e))) != ""
                    liste.Push(s)
                ObjRelease(e)
            }
            ObjRelease(dizi)
        }
        UiaSal(kosul)
    }
    return liste
}

; LiveChat'in açık olduğu tarayıcı penceresi (önce verilen / öndeki pencere)
; desteklenen tarayıcılar (Brave, Chrome, Edge, Opera / Opera GX, Vivaldi, Yandex, Chromium, Firefox)
TarayiciExeleri() => ["brave.exe", "chrome.exe", "msedge.exe", "opera.exe", "vivaldi.exe", "browser.exe", "chromium.exe", "firefox.exe"]
TarayiciMi(h) {
    try {
        exe := WinGetProcessName("ahk_id " h)
        for e in TarayiciExeleri()
            if exe = e
                return true
    }
    return false
}

UyeTarayiciBul(hedef := 0) {
    for h in [hedef, WinExist("A")]
        if h && WinExist("ahk_id " h) && TarayiciMi(h)
            return h
    ; öndeki pencere tarayıcı değilse: LiveChat sayfası açık olan tarayıcı penceresi
    ; (LiveChat sekmelerinin başlığı "Chats - Brave", "Archives - Brave" gibidir)
    tarayicilar := []
    for exe in TarayiciExeleri()
        for h in WinGetList("ahk_exe " exe)
            if WinGetTitle("ahk_id " h) != ""
                tarayicilar.Push(h)
    for h in tarayicilar
        if RegExMatch(WinGetTitle("ahk_id " h), "i)LiveChat|^(\(\d+\)\s*)?(Chats|Archives|Engage|Automate|Team|Reports|Traffic|Customers|Tickets)\b")
            return h
    return tarayicilar.Length = 1 ? tarayicilar[1] : 0
}

; açık sohbetteki üyenin adı ("" = bulunamadı)
UyeAdiOku(hedef := 0, &neden := "") {
    neden := ""
    pencere := UyeTarayiciBul(hedef)
    if !pencere {
        neden := "LiveChat'in açık olduğu tarayıcı penceresi bulunamadı."
        return ""
    }
    try uia := UiaNesnesi()
    catch {
        neden := "Windows UI Automation başlatılamadı."
        return ""
    }
    ; Chromium sayfa erişilebilirliğini ancak istenince açar: sayfa penceresine WM_GETOBJECT gönder
    try SendMessage(0x3D, 0, 1, "Chrome_RenderWidgetHostHWND1", "ahk_id " pencere)
    ad := ""
    loop 3 {                                         ; ilk denemede tarayıcı erişilebilirliği yeni açılıyor olabilir
        kok := 0
        try ComCall(6, uia, "ptr", pencere, "ptr*", &kok)        ; ElementFromHandle
        if !kok {
            neden := "Tarayıcı penceresine erişilemedi."
            return ""
        }
        WinGetPos(&wx, , &ww, , "ahk_id " pencere)
        enUst := UyeAdiEtikettenBul(kok, wx + ww * 0.5)    ; sağdaki Details paneli
        ObjRelease(kok)
        if enUst != "" {
            ad := enUst
            break
        }
        neden := "Sağdaki Details panelinde üyenin adı bulunamadı (panel açık mı?)."
        Sleep(500)
    }
    return UyeAdiTemizle(ad)
}

; ---- ısınma: %isim% ilk kullanımda gecikmesin ----
; İlk okumada Windows UI Automation başlatılır ve tarayıcı sayfanın erişilebilirlik bilgisini
; o an hazırlamaya başlar (1-2 sn sürebilir). Program açılınca ve 90 sn'de bir bunu önceden yapar:
; LiveChat penceresi bulunursa tarayıcıya "erişilebilirlik açık kalsın" denir, yeni bir pencerede
; bir kez de deneme okuması yapılır. Sohbete hiçbir şey yazılmaz, ekranda bir şey görünmez.
UyeIsinma() {
    static sonPencere := 0
    try {
        if !AYAR.UyeAdi
            return
        pencere := UyeTarayiciBul(0)
        if !pencere
            return
        uia := UiaNesnesi()
        try SendMessage(0x3D, 0, 1, "Chrome_RenderWidgetHostHWND1", "ahk_id " pencere, , , , 1500)   ; WM_GETOBJECT
        if pencere = sonPencere
            return
        sonPencere := pencere
        kok := 0
        ComCall(6, uia, "ptr", pencere, "ptr*", &kok)        ; ElementFromHandle
        if kok {
            WinGetPos(&wx, , &ww, , "ahk_id " pencere)
            UyeAdiEtikettenBul(kok, wx + ww * 0.5)              ; deneme okuması (sonuç kullanılmaz)
            ObjRelease(kok)
        }
    }
}

; sağ yarıdaki (Details paneli) yazıları sırayla gezer:
;   1) Pre-chat form'daki "Adınız" etiketinden sonraki yazı = üyenin bağlanırken yazdığı ad
;   2) yoksa "General info" başlığından sonraki ilk ad (avatar harfi atlanır)
UyeAdiEtikettenBul(kok, solSinir) {
    uia := UiaNesnesi(), adiniz := "", genel := "", durum := ""
    try {
        ComCall(21, uia, "ptr*", &kosul := 0)
        ComCall(6, kok, "int", 4, "ptr", kosul, "ptr*", &dizi := 0)
        if dizi {
            ComCall(3, dizi, "int*", &n := 0)
            loop n {
                ComCall(4, dizi, "int", A_Index - 1, "ptr*", &e := 0)
                if UiaTip(e) = 50020 && UiaKutu(e).x > solSinir {
                    s := Trim(UiaAd(e), " `t`r`n" Chr(160))
                    if s != "" && !RegExMatch(s, "^[:\-–•]+$") {        ; "Adınız" ile ad arasındaki ":" atlanır
                        if durum = "adiniz" {
                            adiniz := s, durum := ""
                        } else if durum = "genel" && StrLen(s) > 1 {
                            genel := s, durum := ""
                        } else if RegExMatch(s, "i)^(Adınız|Adınız Soyadınız|Ad Soyad|Adı Soyadı|İsim|İsminiz|Name|Your name)\s*:?$")
                            durum := "adiniz"
                        else if s = "General info" && genel = ""
                            durum := "genel"
                    }
                }
                ObjRelease(e)
                if adiniz != ""
                    break
            }
            ObjRelease(dizi)
        }
        UiaSal(kosul)
    }
    return adiniz != "" ? adiniz : genel
}

; "serdar köse" -> "Serdar" (sadece ad) ; e-posta ya da anlamsız ise boş
UyeAdiTemizle(ad) {
    ad := Trim(RegExReplace(ad, "\s+", " "))
    if ad = "" || InStr(ad, "@") || RegExMatch(ad, "^\d+$")
        return ""
    ; ad soyad yazılmışsa sadece ilk kelime (ad) alınır:  "serdar köse" -> "Serdar"
    ad := StrSplit(ad, " ")[1]
    ; tamamı büyük / küçük yazılmışsa baş harfleri büyüt (Türkçe i/ı dahil)
    if ad == StrUpper(ad) || ad == StrLower(ad)
        ad := TurkceBaslik(ad)
    return ad
}

TurkceBaslik(s) {
    sonuc := "", yeni := true
    loop parse s {
        c := A_LoopField
        if yeni {
            c := c == "i" ? "İ" : c == "ı" ? "I" : StrUpper(c)
        } else {
            c := c == "I" ? "ı" : c == "İ" ? "i" : StrLower(c)
        }
        sonuc .= c, yeni := (c = " " || c = "-")
    }
    return sonuc
}

; Ayarlar'da "%isim%" kapalıyken: sadece kodu çıkarır, Bey / Hanım yerinde kalır
;   "%isim% Bey, merhabalar, hoş geldiniz."  ->  "Bey, merhabalar, hoş geldiniz."
; Ayarlar'da kapalıyken (kutu işaretli): %isim% -> "XX", %hitap% -> "Bey"
;   "%isim% %hitap%, merhabalar"  ->  "XX Bey, merhabalar"
IsimKoduKaldir(metin) {
    metin := RegExReplace(metin, "i)%isim%", "XX")
    metin := RegExReplace(metin, "i)%hitap%", "Bey")
    return metin
}
IsimKoduVar(metin) => InStr(metin, "%isim%") || InStr(metin, "%hitap%")

; kapatırken silinen kodların eski hâli (kutu geri alınınca geri yüklenir)
IsimYedekDosyasi() => A_ScriptDir "\isim_yedek.txt"
IsimKacis(s) => StrReplace(StrReplace(StrReplace(StrReplace(s, "\", "\\"), "`t", "\t"), "`r", ""), "`n", "\n")
IsimKacisCoz(s) {
    sonuc := "", i := 1
    while i <= StrLen(s) {
        c := SubStr(s, i, 1)
        if c = "\" && i < StrLen(s) {
            d := SubStr(s, i + 1, 1)
            sonuc .= d == "n" ? "`n" : d == "t" ? "`t" : d
            i += 2
        } else
            sonuc .= c, i += 1
    }
    return sonuc
}

; %isim% kodu için: okuyamazsa sorar
UyeAdiKodu(hedef) {
    global SonUyeAdi
    ad := UyeAdiOku(hedef, &neden)
    SonUyeAdi := ad
    if ad != ""
        return ad
    Log("UYARI", "%isim%: " neden)
    static yazildi := false
    if !yazildi {                                    ; ilk başarısızlıkta sayfanın yapısını teşhis için kaydet
        yazildi := true
        try UiaAgacYaz(UyeTarayiciBul(hedef), A_ScriptDir "\uye_isim_test.txt")
        catch as hata
            Log("HATA", "Teşhis dosyası yazılamadı: " hata.Message)
    }
    r := TemaliGiris("Üyenin adı otomatik okunamadı:`n" neden "`n`nAdı yaz (boş bırakırsan ad yazılmaz):", "Üye adı", "", 380)
    if r.Result != "OK"
        return ""
    return Trim(r.Value)
}

; Araçlar › Üye adını okumayı dene  (3 saniye içinde LiveChat sekmesine geç)
UyeAdiDene(*) {
    sonuc := MsgBox("Tamam'a bastıktan sonra 3 saniye içinde tarayıcıdaki LiveChat sekmesine geç ve bir sohbet aç.`n`nProgram sağdaki Details bölümünden üyenin adını okumaya çalışacak.", "Üye adını okumayı dene", "OKCancel Iconi")
    if sonuc != "OK"
        return
    Sleep(3000)
    hedef := WinExist("A")
    t0 := A_TickCount
    ad := UyeAdiOku(hedef, &neden)
    sure := A_TickCount - t0
    if ad != "" {
        Log("BILGI", "Üye adı okundu: " ad " (" sure " ms)")
        MsgBox("✔ Okunan ad:  " ad "`n`nMesajda  %isim% Bey, merhabalar  yazarsan şöyle gider:`n" ad " Bey, merhabalar`n`n(" sure " ms)", "Üye adı", "Iconi")
        return
    }
    dosya := A_ScriptDir "\uye_isim_test.txt"
    try UiaAgacYaz(UyeTarayiciBul(hedef), dosya)
    MsgBox("✖ Ad okunamadı.`n" neden "`n`nSayfanın yapısı şu dosyaya yazıldı:`n" dosya "`n`nBu dosyayı Claude'a gönder, okumayı ona göre düzeltsin.", "Üye adı", "Icon!")
}

; teşhis: sayfadaki öğeleri (tip, sınıf, ad, konum) dosyaya yazar
UiaAgacYaz(pencere, dosya) {
    s := "Teşhis " FormatTime(, "dd.MM.yyyy HH:mm:ss") "`n"
    try {
        if !pencere
            throw Error("Tarayıcı penceresi bulunamadı")
        s .= "Pencere: " WinGetTitle("ahk_id " pencere) "  (" WinGetProcessName("ahk_id " pencere) ")`n"
        for k in WinGetControls("ahk_id " pencere)
            s .= "  kontrol: " k "`n"
        try SendMessage(0x3D, 0, 1, "Chrome_RenderWidgetHostHWND1", "ahk_id " pencere)
        Sleep(500)
        uia := UiaNesnesi()
        ComCall(6, uia, "ptr", pencere, "ptr*", &kok := 0)
        s .= "kök: " (kok ? "var" : "YOK") "`n"
        ComCall(21, uia, "ptr*", &kosul := 0)
        ComCall(6, kok, "int", 4, "ptr", kosul, "ptr*", &dizi := 0)
        n := 0
        if dizi
            ComCall(3, dizi, "int*", &n)
        s .= n " öğe`n`n"
        loop Min(n, 8000) {
            ComCall(4, dizi, "int", A_Index - 1, "ptr*", &e := 0)
            sinif := UiaSinif(e), ad := UiaAd(e)
            if sinif != "" || ad != "" {
                k := UiaKutu(e)
                s .= UiaTip(e) "`t" sinif "`t" SubStr(StrReplace(StrReplace(ad, "`r", " "), "`n", " "), 1, 60) "`t" k.x "," k.y "`n"
            }
            ObjRelease(e)
        }
        if dizi
            ObjRelease(dizi)
        ObjRelease(kosul), ObjRelease(kok)
    } catch as hata {
        s .= "`nHATA: " hata.Message " (" hata.What " satır " hata.Line ")`n"
        Log("HATA", "Üye adı teşhisi: " hata.Message)
    }
    f := FileOpen(dosya, "w", "UTF-8"), f.Write(s), f.Close()
}

; ============================================================
;  ⏱ LiveChat cevap süresi sayacını kurmadan başlatır (uzanti.ahk › «Kurmadan başlat»)
;  livechat\livechat_sayac_KOD.txt içindeki kodu tarayıcıdaki LiveChat
;  sekmesinin konsoluna (F12 › Console) yapıştırıp çalıştırır, konsolu kapatır.
;  (Sayaç zaten çalışıyorsa kod kendini ikinci kez yüklemez.)
; ============================================================
; geliştirici konsolu ile yükler (bütün tarayıcılar)
;   Opera / Opera GX: Ctrl+Shift+J (F12 çalışmıyor), konsol daha yavaş açıldığı için daha uzun beklenir
;   diğerleri: F12  (Ctrl+Shift+J, AMD Radeon'un "Anında GIF" kısayoluyla çakışır)
SayacKonsolIle(kod, opera := false) {
    tus := opera ? "^+j" : "{F12}"
    Send(tus)
    Sleep(opera ? 3500 : 2500)                   ; konsolun açılıp yazmaya hazır olması için
    SayacSayfaDenetle()                          ; bu arada başka sekmeye / sohbete geçildiyse dur
    ; Yapıştırma izni: tarayıcı "allow pasting" uyarısını ancak bir yapıştırma DENENİNCE gösterir.
    ; 1) zararsız bir deneme yapıştır ("1")  -> izin yoksa uyarı çıkar, varsa satıra 1 yazılır
    ; 2) izin cümlesini yaz + Enter. Tarayıcı Türkçe ise cümle de Türkçe istenir ("yapıştırmaya izin ver"),
    ;    o yüzden ikisi de yazılır (yanlış olan zararsız bir hata verir, sayfaya bir şey olmaz)
    ; 3) satırı temizle, asıl kodu yapıştır + Enter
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
    SayacSayfaDenetle()                          ; asıl kodu yapıştırmadan önce son kez
    PanoyaYaz(kod)
    Send("^v")
    Sleep(opera ? 1500 : 900)
    Send("{Enter}")
    Sleep(opera ? 1500 : 900)
    Send(tus)                                    ; konsolu kapat
}

; Sayaç sadece LiveChat'in «Engage» sayfasında başlatılır: orada mesaj yazılacak sohbet kutusu
; olmadığı için, konsol açılmasa bile kod yanlışlıkla bir üyeye gönderilemez.
; (Konsol ayrı pencerede açıldıysa başlığı "DevTools - my.livechatinc.com/engage/..." olur.)
SayacSayfaUygun(baslik) => RegExMatch(baslik, "i)^(\(\d+\)\s*)?Engage\b") || RegExMatch(baslik, "i)^DevTools\b.*/engage")

SayacSayfaDenetle() {
    baslik := ""
    try baslik := WinGetTitle("A")
    if !SayacSayfaUygun(baslik)
        throw Error("Öndeki sayfa artık LiveChat'in Engage sayfası değil, güvenlik için durduruldu.`n(Öndeki pencere: " baslik ")")
}

; "Önce Engage sayfasına geç" penceresi (resimli anlatım: livechat\engage_ipucu.png)
SayacEngageUyari() {
    t := AktifTema()
    sahip := (IsSet(G) && IsObject(G) && DllCall("IsWindowVisible", "Ptr", G.Hwnd)) ? G : ""
    bg := Gui((sahip ? "+Owner" sahip.Hwnd " " : "") "-MinimizeBox +AlwaysOnTop", "LiveChat sayacı")
    bg.SetFont("s10", "Segoe UI")
    serit := bg.Add("Text", "x0 y0 w6 h300")
    bg.SetFont("s24 bold")
    ikon := bg.Add("Text", "x24 y20 w44 h44 Center", "⚠")
    bg.SetFont("s13 bold")
    bg.Add("Text", "x80 y20 w420", "Önce Engage sayfasına geç")
    bg.SetFont("s10 norm")
    bg.Add("Text", "x80 y+6 w420", "Güvenlik için sayaç sadece LiveChat'in Engage sayfasında başlatılır. Orada sohbet kutusu olmadığı için kod yanlışlıkla bir üyeye gönderilemez.")
    resim := A_ScriptDir "\livechat\engage_ipucu.png"
    if FileExist(resim)
        bg.Add("Picture", "x80 y+14 w420 h140 Border", resim)
    bg.SetFont("s10 bold")
    bg.Add("Text", "x80 y+14 w420", "Yapman gerekenler")
    bg.SetFont("s10 norm")
    bg.Add("Text", "x80 y+4 w420", "1.  LiveChat'te soldaki menüden «Engage»e tıkla.`n2.  Sonra ⏱ «Sayacı başlat» › «Kurmadan başlat»a tekrar bas.`n3.  Sayaç başlayınca «Chats»e dönebilirsin; sayaç çalışmaya devam eder.")
    alt := bg.Add("Text", "x80 y+0 w1 h1")
    alt.GetPos(, &ay)
    by := ay + 18
    bg.SetFont("s10 bold")
    bt := bg.Add("Button", "x390 y" by " w110 h32 Default", "Tamam")
    bg.SetFont("s10 norm")
    bt.OnEvent("Click", (*) => bg.Destroy())
    bg.OnEvent("Close", (*) => bg.Destroy())
    bg.OnEvent("Escape", (*) => bg.Destroy())
    TemaUygula(bg)
    try PencereSimgesi(bg)
    serit.Move(, , , by + 52)
    serit.Opt("BackgroundE65100")
    ikon.SetFont("cE65100")
    hwnd := bg.Hwnd
    if sahip
        sahip.Opt("+Disabled")
    EkrandaGoster(bg, "w524 h" by + 52)
    bt.Focus()
    WinWaitClose("ahk_id " hwnd)
    if sahip {
        sahip.Opt("-Disabled")
        try WinActivate("ahk_id " sahip.Hwnd)
    }
}

PanoyaYaz(metin) {
    A_Clipboard := ""
    A_Clipboard := metin
    if !ClipWait(2)
        throw Error("Pano hazırlanamadı")
    Sleep(100)
}

; Ayarlar'daki süre ve ses, sayfaya kodla birlikte gönderilir
SayacAyarKodu() => "window.KS_SAYAC_AYAR={sinir:" AYAR.SayacSinir ",kirmizi:" AYAR.SayacKirmizi
    . ",ton:'" AYAR.SayacTon "',seviye:" AYAR.SayacSeviye "};"

SayacKonsolBaslat(*) {
    dosya := A_ScriptDir "\livechat\livechat_sayac_KOD.txt"
    if !FileExist(dosya) {
        Bildir("Sayaç kodu bulunamadı", "Şu dosya yok:`n" dosya, "hata", "LiveChat sayacı")
        return
    }
    pencere := UyeTarayiciBul(0)
    if !pencere {
        Bildir("LiveChat bulunamadı", "Tarayıcında LiveChat sekmesini aç (seçili sekme olsun), sonra tekrar dene.`n`nDesteklenen: Brave, Chrome, Edge, Opera, Opera GX, Vivaldi, Yandex, Firefox", "uyari", "LiveChat sayacı")
        return
    }
    ; güvenlik: sadece Engage sayfasında (sohbet kutusu yok -> kod üyeye gidemez)
    baslik := WinGetTitle("ahk_id " pencere)
    if !SayacSayfaUygun(baslik) {
        Log("UYARI", "Sayaç başlatılmadı: Engage sayfasında değil (" baslik ")")
        SayacEngageUyari()
        return
    }
    kod := SayacAyarKodu() "`n" FileRead(dosya, "UTF-8")
    eskiPano := ClipboardAll()
    try {
        WinActivate("ahk_id " pencere)
        if !WinWaitActive("ahk_id " pencere, , 3)
            throw Error("Tarayıcı öne getirilemedi")
        Sleep(300)
        SayacSayfaDenetle()
        opera := WinGetProcessName("ahk_id " pencere) = "opera.exe"
        SayacKonsolIle(kod, opera)
        Log("BILGI", "LiveChat sayacı konsola yüklendi" (opera ? " (Opera)" : ""))
        TrayTip("Sayaç başlatıldı. Artık «Chats»e dönebilirsin; bir sohbete mesaj gönderince adın yanında süre görünür.", "⏱ LiveChat sayacı")
    } catch as e {
        Log("HATA", "LiveChat sayacı yüklenemedi: " e.Message)
        Bildir("Sayaç başlatılamadı", e.Message, "hata", "LiveChat sayacı")
    }
    Sleep(200)
    A_Clipboard := eskiPano
}

; ---- Ayarlar › LiveChat cevap sayacı: süre seçenekleri ----
SayacSureleri() => [30, 60, 90, 120, 150, 180, 210]          ; kırmızı olma süresi (sınır sabit 4:00)
SayacSureYazi(sn) => Floor(sn / 60) ":" Format("{:02}", Mod(sn, 60))
SayacSureAdlari() {
    a := []
    for sn in SayacSureleri()
        a.Push(SayacSureYazi(sn))
    return a
}
SayacSureSira(sn) {
    for i, v in SayacSureleri()
        if v = sn
            return i
    return 4                                   ; 2:00
}

; süre seçilince hemen kaydedilir (seçimlere karışılmaz)
SayacAyarSec() {
    s := SayacSureleri()
    sinir := AYAR.SayacSinir, kirmizi := s[AyarK["SayacKirmizi"].Value]
    AYAR.SayacKirmizi := kirmizi
    AyarYaz("SayacKirmiziSn", kirmizi)
    AYAR.SayacTon := SayacSesTonlari()[AyarK["SayacTon"].Value][1]
    AYAR.SayacSeviye := AyarK["SayacSeviye"].Value
    AyarYaz("SayacSesTon", AYAR.SayacTon), AyarYaz("SayacSesSeviye", AYAR.SayacSeviye)
    SB.SetText("  ⏱ Uyarı sesi: " SayacSureYazi(kirmizi) (kirmizi + 60 < sinir ? ", " SayacSureYazi(kirmizi + 60) : "")
        . " ve " SayacSureYazi(sinir) " sonra  —  uzantıyı kurduysan bu ayarı uzantının simgesinden yap")
}

; ---- uyarı sesi: ton seçenekleri  [anahtar, ad, [[frekans Hz, süre sn, gecikme ms], ...]] ----
;      (aynı tablo livechat_sayac.user.js içinde de var; sayfa sesi tarayıcıda çalar)
SayacSesTonlari() => [
    ["orta",   "Kısa bip (orta)",    [[880, 0.25, 0], [880, 0.25, 350]]],
    ["ince",   "Kısa bip (ince)",    [[1320, 0.25, 0], [1320, 0.25, 350]]],
    ["kalin",  "Kısa bip (kalın)",   [[520, 0.3, 0], [520, 0.3, 380]]],
    ["ding",   "Ding-dong",          [[988, 0.35, 0], [784, 0.55, 380]]],
    ["uclu",   "Üçlü yükselen",      [[660, 0.18, 0], [880, 0.18, 200], [1175, 0.3, 400]]],
    ["zil",    "Zil (hızlı tekrar)", [[1046, 0.1, 0], [1046, 0.1, 140], [1046, 0.1, 280], [1046, 0.1, 420]]],
    ["kapali", "Ses yok",            []]
]
SayacTonSira(anahtar) {
    for i, t in SayacSesTonlari()
        if t[1] = anahtar
            return i
    return 1
}

; ▶ Dene: seçili tonu, seçili ses seviyesiyle burada çalar (sayfadaki sesin aynısı)
SayacSesDene(*) {
    t := SayacSesTonlari()[AyarK["SayacTon"].Value], seviye := AyarK["SayacSeviye"].Value
    if !t[3].Length
        return
    ; ses bellekten çalınır (dosya kilitlenmesin diye); çalarken tampon silinmesin diye saklanır
    static calan := ""
    try {
        DllCall("winmm\PlaySoundW", "Ptr", 0, "Ptr", 0, "UInt", 0)       ; önceki sesi durdur
        calan := SayacWav(t[3], 0.4 * seviye / 100)
        DllCall("winmm\PlaySoundW", "Ptr", calan.Ptr, "Ptr", 0, "UInt", 0x0004 | 0x0001)   ; SND_MEMORY | SND_ASYNC
    } catch as e
        Log("HATA", "Sayaç sesi çalınamadı: " e.Message)
}

; notalardan WAV (bellekte) üretir (sinüs + sönümlenen ses, tarayıcıdaki gibi)
SayacWav(notalar, kazanc) {
    hz := 22050, toplam := 0
    for n in notalar
        toplam := Max(toplam, n[3] / 1000 + n[2])
    adet := Ceil((toplam + 0.05) * hz)
    ornek := []
    ornek.Length := adet
    loop adet
        ornek[A_Index] := 0.0
    for n in notalar {
        bas := Round(n[3] / 1000 * hz), uzun := Round(n[2] * hz)
        oran := (0.001 / kazanc) ** (1 / Max(1, uzun))   ; kazanc -> 0.001 üstel sönüm
        g := kazanc, w := 2 * 3.14159265 * n[1] / hz
        loop uzun {
            i := bas + A_Index
            if i > adet
                break
            ornek[i] += g * Sin(w * A_Index)
            g *= oran
        }
    }
    b := Buffer(44 + adet * 2, 0)
    Yaz4(s, ofs) {                                    ; 4 harfli başlık (ASCII)
        loop parse s
            NumPut("UChar", Ord(A_LoopField), b, ofs + A_Index - 1)
    }
    Yaz4("RIFF", 0), NumPut("UInt", 36 + adet * 2, b, 4)
    Yaz4("WAVE", 8), Yaz4("fmt ", 12)
    NumPut("UInt", 16, b, 16), NumPut("UShort", 1, b, 20), NumPut("UShort", 1, b, 22)
    NumPut("UInt", hz, b, 24), NumPut("UInt", hz * 2, b, 28), NumPut("UShort", 2, b, 32), NumPut("UShort", 16, b, 34)
    Yaz4("data", 36), NumPut("UInt", adet * 2, b, 40)
    loop adet {
        v := Round(Max(-1, Min(1, ornek[A_Index])) * 32767)
        NumPut("Short", v, b, 44 + (A_Index - 1) * 2)
    }
    return b
}

; ============================================================
;  %hitap%  ->  Bey / Hanım
;  Yapıştırmadan hemen önce imlecin yanında küçük bir soru çıkar:
;     B = Bey     H = Hanım     Esc = vazgeç
;  Tuşlar sohbete yazılmaz (yakalanır). Düğmelere fareyle de basılabilir.
; ============================================================
HitapSor(uyeAdi := "") {
    secim := "", kalan := 150                          ; 15 sn (0,1 sn adımlarla)
    t := AktifTema()
    vurgu := t.vurgu
    hg := Gui("+AlwaysOnTop -Caption +ToolWindow", "Hitap")
    hg.BackColor := t.arka
    hg.MarginX := 0, hg.MarginY := 0
    ; üstte renkli şerit
    hg.Add("Text", "x0 y0 w300 h5 Background" vurgu)
    ; başlık
    hg.SetFont("s11 bold c" t.yazi, "Segoe UI")
    hg.Add("Text", "x18 y16 w200", "Hitap seç")
    hg.SetFont("s8 norm c" t.soluk)
    hg.Add("Text", "x220 y19 w64 Right", "Esc: vazgeç")
    hg.SetFont("s9 norm c" t.soluk)
    hg.Add("Text", "x18 y+2 w266", uyeAdi != "" ? uyeAdi " için:" : "Mesajda nasıl hitap edilsin?")
    ; iki büyük kart:  Bey [B]   Hanım [H]
    for i, k in [["Bey", "B"], ["Hanım", "H"]] {
        x := 18 + (i - 1) * 140
        zemin := hg.Add("Text", "x" x " y64 w126 h78 Background" t.kutu)
        hg.SetFont("s16 bold c" t.yazi)
        ad := hg.Add("Text", "x" x " y76 w126 h32 Center BackgroundTrans", k[1])
        hg.SetFont("s9 bold cFFFFFF")
        tus := hg.Add("Text", "x" x + 49 " y112 w28 h20 Center 0x200 Background" vurgu, k[2])
        for c in [zemin, ad, tus]
            c.OnEvent("Click", KartTik.Bind(k[1]))
    }
    hg.SetFont("s8 norm c" t.soluk)
    hg.Add("Text", "x18 y150 w266 Center", "Klavyeden  B  ya da  H  tuşuna bas")
    ; alttaki süre çubuğu (15 sn sonra kendiliğinden kapanır)
    bar := hg.Add("Progress", "x0 y174 w300 h4 Range0-150 Background" t.arka " c" vurgu, 150)

    ih := InputHook("L1", "{Esc}")                     ; B / H tuşunu yakalar (sohbete yazılmaz)
    ; farenin olduğu yerde aç: iki kart tam fare imlecinin altına gelsin (tıklaması kolay olsun)
    CoordMode("Mouse", "Screen")
    MouseGetPos(&mx, &my)
    px := mx - 150, py := my - 100
    ; farenin bulunduğu ekranın sınırları içinde kalsın
    sl := 0, su := 0, sr := A_ScreenWidth, sa := A_ScreenHeight
    loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index, &l, &u, &r, &a)
        if mx >= l && mx < r && my >= u && my < a {
            sl := l, su := u, sr := r, sa := a
            break
        }
    }
    px := Min(Max(sl + 4, px), sr - 304), py := Min(Max(su + 4, py), sa - 182)
    ih.Start()                                          ; tuşlar pencere görünmeden önce de yakalansın
    hg.Show("NoActivate x" px " y" py " w300 h178")
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hg.Hwnd, "Int", 33, "Int*", 2, "Int", 4)   ; yuvarlak köşe

    SetTimer(GeriSay, 100)
    loop {
        if A_Index > 1
            ih.Start()
        ih.Wait()
        if secim != "" || ih.EndReason != "Max"         ; tıklandı / Esc / süre doldu
            break
        tus := StrLower(ih.Input)
        if tus = "b" || tus = "h" {
            secim := tus = "b" ? "Bey" : "Hanım"
            break
        }
        SoundBeep(400, 60)                              ; başka tuş: tekrar bekle
    }
    SetTimer(GeriSay, 0)
    ; beklemeden kapan: pencere hemen gizlenir, mesaj anında yapıştırılır (silme işi arkada)
    hg.Hide()
    SetTimer(() => hg.Destroy(), -300)
    return secim

    KartTik(deger, *) {
        secim := deger
        ih.Stop()
    }
    GeriSay() {
        kalan--
        try bar.Value := kalan
        if kalan <= 0
            ih.Stop()
    }
}
