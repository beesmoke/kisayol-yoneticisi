; ============================================================
;  guncelle.ahk  -  GitHub'dan otomatik güncelleme
;
;  GitHub deposunda (repo) programın dosyaları + "guncelleme.txt" durur:
;      surum=2026.12.24.1
;      dosya=Kısayol.ahk
;      dosya=lib/arayuz.ahk
;      ...
;  Program açılınca (ve 3 saatte bir) guncelleme.txt'ye bakar. Sürüm, bilgisayardaki
;  surum.txt'den yeniyse "Güncelleştirme mevcut" penceresi çıkar; "Şimdi yükle" denince:
;    1) listedeki dosyalar indirilir (biri bile inmezse hiçbir şey değişmez)
;    2) eski dosyalar yedek\guncelleme_oncesi_<eski sürüm>\ klasörüne kopyalanır
;    3) yeni dosyalar yerine konur, surum.txt yazılır, program yeniden başlar
;  KİŞİSEL DOSYALARA ASLA DOKUNULMAZ: mesajlar.txt, ayarlar.ini, notlar.txt, gecmis\ ...
; ============================================================

; GitHub deposunun ham dosya adresi (sonunda / olmalı). ayarlar.ini [Guncelleme] Kaynak= ile değiştirilebilir.
GuncellemeVarsayilanKaynak() => "https://raw.githubusercontent.com/beesmoke/kisayol-yoneticisi/main/"

GuncellemeKaynagi() {
    k := ""
    try k := Trim(IniRead(AYAR_DOSYASI, "Guncelleme", "Kaynak", ""))
    if k = ""
        k := GuncellemeVarsayilanKaynak()
    if InStr(k, "/KULLANICI/")                       ; henüz ayarlanmadı
        return ""
    return RTrim(k, "/") "/"
}

; güncellemeden sonra program yeniden başlayınca pencere açık gelsin (tepside kalmasın)
GuncellemeSonrasiAcDosyasi() => A_Temp "\kisayol_guncelleme_ac.txt"

GuncellemeSonrasiAc() {
    ; güncellemeden hemen sonra mı açıldık? (yeni programın bıraktığı not ya da eski sürümlerin
    ; de yaptığı gibi son 3 dakikada oluşturulmuş "yedek\guncelleme_oncesi_*" klasörü)
    f := GuncellemeSonrasiAcDosyasi()
    yeni := FileExist(f) != ""
    try FileDelete(f)
    onceki := ""                              ; aynı güncelleme için bir kez göster
    try onceki := IniRead(AYAR_DOSYASI, "Guncelleme", "SonBildirilen", "")
    loop files A_ScriptDir "\yedek\guncelleme_oncesi_*", "D" {
        if A_LoopFileName != onceki && DateDiff(A_Now, A_LoopFileTimeCreated, "Seconds") < 180 {
            yeni := true
            try IniWrite(A_LoopFileName, AYAR_DOSYASI, "Guncelleme", "SonBildirilen")
            break
        }
    }
    if yeni
        SetTimer(GuncellendiGoster, -400)
}

; pencereyi aç, öne getir ve "Güncellendi" bilgisini göster
GuncellendiGoster() {
    YoneticiAc()
    try {
        WinRestore("ahk_id " G.Hwnd)
        G.Opt("+AlwaysOnTop")                 ; başka pencerelerin arkasında kalmasın
        WinActivate("ahk_id " G.Hwnd)
        G.Opt("-AlwaysOnTop")
    }
    ad := ProgramSurumAdi(), surum := YerelSurum()
    notlar := ""
    try notlar := GuncellemeNotlari(FileRead(A_ScriptDir "\yenilikler.txt", "UTF-8"))
    satirlar := StrSplit(notlar, "`n"), kisa := ""
    for i, st in satirlar {
        if i > 6 {
            kisa .= "•  … (tamamı için «🆕 Yenilikler»)"
            break
        }
        kisa .= st "`n"
    }
    Log("BILGI", "Güncelleştirme sonrası açıldı: " (ad != "" ? ad " / " : "") surum)
    Bildir("Güncelleştirme tamamlandı", "Kısayol Yöneticisi " (ad != "" ? ad : surum) " sürümüne güncelleştirildi."
        . (kisa != "" ? "`n`nBu sürümdeki yenilikler:`n" RTrim(kisa, "`n") : ""), "tamam", "Güncelleştirme")
}

; programın genel sürüm adı (ör. "v1.0"): surum_adi.txt (her güncellemede GitHub'dan gelir)
ProgramSurumAdi() {
    s := ""
    try s := Trim(FileRead(A_ScriptDir "\surum_adi.txt", "UTF-8"), " `t`r`n" Chr(0xFEFF))
    if s = ""
        return ""
    return (SubStr(s, 1, 1) = "v" ? "" : "v") s
}

YerelSurum() {
    f := A_ScriptDir "\surum.txt"
    s := ""
    try s := Trim(FileRead(f, "UTF-8"), " `t`r`n" Chr(0xFEFF))
    return s != "" ? s : "0"
}

; "2026.12.24.2" > "2026.12.24.1" ?
SurumYeniMi(yeni, eski) {
    a := StrSplit(yeni, "."), b := StrSplit(eski, ".")
    loop Max(a.Length, b.Length) {
        x := A_Index <= a.Length && IsNumber(a[A_Index]) ? Integer(a[A_Index]) : 0
        y := A_Index <= b.Length && IsNumber(b[A_Index]) ? Integer(b[A_Index]) : 0
        if x != y
            return x > y
    }
    return false
}

; güncellemenin asla dokunmayacağı (kişisel) dosyalar / klasörler
GuncellemeKorunanMi(yol) {
    y := StrLower(StrReplace(yol, "/", "\"))
    for k in ["mesajlar.txt", "ayarlar.ini", "notlar.txt", "hatalar.log", "kısayollar.ini", "isim_yedek.txt", "uye_isim_test.txt", "surum.txt"]
        if y = k
            return true
    for k in ["gecmis\", "yedek\", "uyku\uyuma_ayar.json", "uyku\durum.json", "uyku\kontrol.json"]
        if SubStr(y, 1, StrLen(k)) = k
            return true
    return InStr(y, "..") || SubStr(y, 1, 1) = "\" || InStr(y, ":")     ; klasör dışına çıkamaz
}

; adresteki her parçayı kodlar ("Kısayol.ahk" -> "K%C4%B1sayol.ahk"), / işaretleri kalır
GuncellemeAdres(yol) {
    parca := []
    for p in StrSplit(StrReplace(yol, "\", "/"), "/")
        parca.Push(UriKodla(p))
    s := ""
    for i, p in parca
        s .= (i > 1 ? "/" : "") p
    return GuncellemeTaban() s
}

; Bu denetlemede kullanılan adres. GitHub "main" adresini birkaç dakika önbellekte tutar
; (yeni yüklenen sürüm hemen görünmez); bu yüzden önce son yüklemenin kimliği (commit) sorulur
; ve dosyalar doğrudan o yüklemeden indirilir. Sorulamazsa normal adres kullanılır.
GuncellemeTaban(yeni := "") {
    static taban := ""
    if yeni != ""
        taban := yeni
    return taban != "" ? taban : GuncellemeKaynagi()
}

GuncellemeTazeKaynak(kaynak) {
    if !RegExMatch(kaynak, "i)^https://raw\.githubusercontent\.com/([^/]+)/([^/]+)/([^/]+)/$", &m)
        return kaynak
    try {
        http := ComObject("WinHttp.WinHttpRequest.5.1")
        TlsAyarla(http)
        http.Open("GET", "https://api.github.com/repos/" m[1] "/" m[2] "/commits/" m[3], true)
        http.SetRequestHeader("User-Agent", "KisayolYoneticisi")
        http.SetRequestHeader("Accept", "application/vnd.github.sha")
        http.SetRequestHeader("Cache-Control", "no-cache")
        HttpGonder(http, "", 10000)
        sha := Trim(http.ResponseText)
        if http.Status = 200 && RegExMatch(sha, "^[0-9a-f]{40}$")
            return "https://raw.githubusercontent.com/" m[1] "/" m[2] "/" sha "/"
        Log("UYARI", "Güncelleme: son yükleme kimliği alınamadı (HTTP " http.Status "), normal adres kullanılıyor")
    } catch as e
        Log("UYARI", "Güncelleme: son yükleme kimliği alınamadı (" e.Message "), normal adres kullanılıyor")
    return kaynak
}

GuncellemeIste(adres, ikili := false) {
    http := ComObject("WinHttp.WinHttpRequest.5.1")
    TlsAyarla(http)
    http.Open("GET", adres (InStr(adres, "?") ? "&" : "?") "t=" A_Now A_MSec, true)   ; önbelleğe takılmasın
    http.SetRequestHeader("User-Agent", "KisayolYoneticisi")
    http.SetRequestHeader("Cache-Control", "no-cache")
    HttpGonder(http, "", 20000)
    if http.Status != 200
        throw Error("HTTP " http.Status " — " adres)
    return ikili ? http.ResponseBody : http.ResponseText
}

; ---------- denetle ----------
; Sağ üstteki düğme ve tepsi menüsü: elle denetle. Sonuç düğmenin üstünde ve durum
; çubuğunda gösterilir (pencere kapalıysa Windows bildirimiyle).
GuncellemeElle(*) {
    static calisiyor := false
    if calisiyor
        return
    calisiyor := true
    ani := {n: 0}                                     ; iç fonksiyon yazabilsin diye nesne
    SetTimer(Animasyon, 350)
    Animasyon()
    try sonuc := GuncellemeDenetle(false)
    catch as e
        sonuc := {durum: "hata", mesaj: e.Message}
    SetTimer(Animasyon, 0)
    calisiyor := false
    gorunur := IsSet(G) && IsObject(G) && DllCall("IsWindowVisible", "Ptr", G.Hwnd)
    switch sonuc.durum {
        case "guncel":
            GuncelleButonYazi("✓  Program güncel")
            if gorunur {
                try SB.SetText("  ✓ Kısayol Yöneticisi güncel  —  " SurumMetni())
            } else
                TrayTip("Kullandığın sürüm: " SurumMetni(), "Kısayol Yöneticisi güncel", "Iconi")
            SetTimer(() => GuncelleButonYazi(), -4000)
        case "hata":
            GuncelleButonYazi("⚠  Denetlenemedi")
            if gorunur {
                try SB.SetText("  ⚠ Güncelleştirmeler denetlenemedi  —  " sonuc.mesaj)
            } else
                TrayTip(sonuc.mesaj, "Güncelleştirmeler denetlenemedi", "Iconx")
            SetTimer(() => GuncelleButonYazi(), -6000)
        default:
            GuncelleButonYazi()
    }

    Animasyon() {
        if GuncellemeBekliyor()                       ; yeni sürüm bulundu: düğme «mevcut» yazısında kalsın
            return
        ani.n := Mod(ani.n, 3) + 1
        GuncelleButonYazi("Denetleniyor" SubStr("...", 1, ani.n) SubStr("   ", 1, 3 - ani.n))
    }
}

; yüklü sürüm, okunaklı: "v1.1  (2026.12.25.10)"
SurumMetni() {
    ad := ProgramSurumAdi(), s := YerelSurum()
    return ad != "" ? ad "  (" s ")" : s
}

; GitHub'da bulunan ama henüz yüklenmemiş sürüm ("" = yok). Düğme bu sırada vurgulu görünür.
GuncellemeBekliyor(deger := "") {
    static bekliyor := false
    if deger != ""
        bekliyor := deger
    return bekliyor
}

GuncellemeYeniAd(deger := "") {
    static ad := ""
    if deger != ""
        ad := deger = "-" ? "" : deger
    return ad
}

GuncelleButonYazi(yazi := "") {
    global btnGuncelle
    if !IsSet(btnGuncelle)
        return
    if yazi = ""
        yazi := GuncellemeBekliyor()
            ? "⬆  Güncelleştirme mevcut" (GuncellemeYeniAd() != "" ? "  ·  " GuncellemeYeniAd() : "")
            : "⟳  Güncelleştirmeleri denetle"
    try {
        btnGuncelle.Text := yazi
        SekmeRenkle()
    }
}

; GitHub'daki guncelleme.txt'ye bakar.
;   sessiz = true : arka plan denetimi. Yeni sürüm varsa düğme vurgulanır + bir kez Windows bildirimi.
;   sessiz = false: elle denetim. Yeni sürüm varsa yükleme penceresi açılır.
; Dönüş: {durum: "guncel" | "var" | "hata" | "ayarsiz", mesaj}
GuncellemeDenetle(sessiz := true, *) {
    static bildirilen := ""                          ; arka planda bildirimi yapılmış sürüm
    kaynak := GuncellemeKaynagi()
    if kaynak = ""
        return {durum: "hata", mesaj: "güncelleştirme adresi ayarlanmamış"}
    kaynak := GuncellemeTaban(GuncellemeTazeKaynak(kaynak))    ; önbelleğe takılmadan en son yüklenen
    try {
        metin := GuncellemeIste(kaynak "guncelleme.txt")
    } catch as e {
        Log("UYARI", "Güncelleştirme denetlenemedi: " e.Message)
        return {durum: "hata", mesaj: "sunucuya ulaşılamadı, internet bağlantını kontrol et"}
    }
    surum := "", dosyalar := [], ad := ""
    for satir in StrSplit(StrReplace(metin, "`r"), "`n") {
        satir := Trim(satir)
        if RegExMatch(satir, "i)^surum\s*=\s*(.+)$", &m)
            surum := Trim(m[1])
        else if RegExMatch(satir, "i)^dosya\s*=\s*(.+)$", &m)
            dosyalar.Push(Trim(m[1]))
        else if RegExMatch(satir, "i)^ad\s*=\s*(.+)$", &m)          ; genel sürüm adı (ör. 1.1)
            ad := Trim(m[1])
    }
    if surum = "" || !dosyalar.Length {
        Log("UYARI", "guncelleme.txt okunamadı (sürüm ya da dosya listesi yok)")
        return {durum: "hata", mesaj: "güncelleştirme bilgisi okunamadı"}
    }
    yerel := YerelSurum()
    if !SurumYeniMi(surum, yerel) {
        GuncellemeBekliyor(false), GuncellemeYeniAd("-"), GuncelleButonYazi()
        return {durum: "guncel", mesaj: ""}
    }
    yeniAd := ad != "" ? "v" LTrim(ad, "vV") : surum
    GuncellemeBekliyor(true), GuncellemeYeniAd(yeniAd), GuncelleButonYazi()
    if sessiz {
        ; arka plan: sohbetin ortasında pencere açıp yazılanı (Enter) kapmasın diye sadece bildirim
        if bildirilen != surum {
            bildirilen := surum
            TrayTip("Kısayol Yöneticisi " yeniAd " yüklenmeye hazır.`nYüklemek için sağ üstteki «Güncelleştirme mevcut» düğmesine tıkla.", "Güncelleştirme mevcut", "Iconi")
            Log("BILGI", "Yeni güncelleştirme bulundu: " surum)
        }
        return {durum: "var", mesaj: ""}
    }
    notlar := ""
    try notlar := GuncellemeNotlari(GuncellemeIste(GuncellemeAdres("yenilikler.txt")))
    if GuncellemeSor(yeniAd, ProgramSurumAdi() != "" ? ProgramSurumAdi() : yerel, notlar)
        GuncellemeUygula(surum, dosyalar, ad)
    return {durum: "var", mesaj: ""}
}

; yenilikler.txt'nin ilk bölümü (en yeni tarih) -> kısa metin
GuncellemeNotlari(metin) {
    s := "", bolum := 0
    for satir in StrSplit(StrReplace(metin, "`r"), "`n") {
        satir := Trim(satir, " `t" Chr(0xFEFF))
        if satir = "" || SubStr(satir, 1, 1) = ";"
            continue
        if SubStr(satir, 1, 1) = "#" {
            if ++bolum > 1
                break
            continue
        }
        s .= "•  " RegExReplace(satir, "^[-•*]\s*") "`n"
    }
    return RTrim(s, "`n")
}

; "Güncelleştirme mevcut" penceresi  ->  true = şimdi yükle
GuncellemeSor(yeniAd, yerelAd, notlar) {
    t := AktifTema()
    sonuc := {v: false}
    sahip := (IsSet(G) && IsObject(G) && DllCall("IsWindowVisible", "Ptr", G.Hwnd)) ? G : ""
    g := Gui((sahip ? "+Owner" sahip.Hwnd " " : "") "+AlwaysOnTop -MinimizeBox", "Güncelleştirme")
    g.MarginX := 24, g.MarginY := 20
    g.SetFont("s24", "Segoe UI Symbol")
    ikon := g.Add("Text", "x24 y20 w44 h44 Center 0x200", "⬆")
    g.SetFont("s14 bold", "Segoe UI")
    baslik := g.Add("Text", "x80 y18 w440", "Güncelleştirme mevcut")
    g.SetFont("s10 norm")
    g.Add("Text", "x80 y+2 w440", "Kısayol Yöneticisi " yeniAd " yüklenmeye hazır.")
    ; sürüm satırı
    g.SetFont("s9 norm")
    TemaSoluk(g.Add("Text", "x80 y+10 w90", "Yüklü sürüm"))
    TemaSoluk(g.Add("Text", "x+10 yp w90", "Yeni sürüm"))
    g.SetFont("s11 norm")
    g.Add("Text", "x80 y+0 w90", yerelAd)
    g.SetFont("s11 bold")
    yeniYazi := g.Add("Text", "x+10 yp w200", yeniAd)
    ; yenilikler
    TemaCizgi(g.Add("Text", "x24 y+16 w496 h1"))
    g.SetFont("s10 bold")
    g.Add("Text", "x24 y+12 w496", "Bu sürümdeki yenilikler")
    g.SetFont("s10 norm")
    liste := notlar != "" ? StrReplace(notlar, "`n", "`r`n") : "Bu sürüm için not eklenmemiş."
    g.Add("Edit", "x24 y+6 w496 h150 ReadOnly Multi VScroll -WantReturn -E0x200 +Border", liste)
    g.SetFont("s9 norm")
    TemaSoluk(g.Add("Text", "x24 y+10 w496", "Kısayolların, ayarların ve notların korunur. Mevcut dosyalar yedek klasörüne alınır; işlem bitince program kendini yeniden başlatır."))
    ; düğmeler
    g.SetFont("s10 bold")
    bt := g.Add("Button", "x" (24 + 496 - 272) " y+18 w140 h34 Default", "Şimdi yükle")
    g.SetFont("s10 norm")
    sn := g.Add("Button", "x+8 w124 h34", "Daha sonra")
    bt.OnEvent("Click", (*) => (sonuc.v := true, g.Destroy()))
    sn.OnEvent("Click", (*) => g.Destroy())
    g.OnEvent("Escape", (*) => g.Destroy())
    g.OnEvent("Close", (*) => g.Destroy())
    TemaUygula(g)
    try PencereSimgesi(g)
    ikon.SetFont("c" t.vurgu), baslik.SetFont("c" t.vurgu), yeniYazi.SetFont("c" t.vurgu)
    h := g.Hwnd
    if sahip
        sahip.Opt("+Disabled")
    EkrandaGoster(g, "w544")
    bt.Focus()
    WinWaitClose("ahk_id " h)
    if sahip {
        sahip.Opt("-Disabled")
        try WinActivate("ahk_id " sahip.Hwnd)
    }
    return sonuc.v
}

; Güncelleştirme sırasında ilerleme penceresi: .Yaz(metin, deger) / .Kapat()
GuncellemeIlerleme(toplam) {
    t := AktifTema()
    g := Gui("+AlwaysOnTop -MinimizeBox -SysMenu", "Güncelleştiriliyor")
    g.MarginX := 24, g.MarginY := 20
    g.SetFont("s12 bold", "Segoe UI")
    bas := g.Add("Text", "x24 y20 w420", "Kısayol Yöneticisi güncelleştiriliyor")
    g.SetFont("s10 norm")
    durum := g.Add("Text", "x24 y+8 w420", "Hazırlanıyor…")
    cubuk := g.Add("Progress", "x24 y+10 w420 h6 Range0-" Max(toplam, 1) " c" t.vurgu " Background" (t.koyu ? "3A3A3C" : "DADDE1"), 0)
    g.SetFont("s9 norm")
    TemaSoluk(g.Add("Text", "x24 y+10 w420", "Lütfen programı kapatma."))
    TemaUygula(g)
    try PencereSimgesi(g)
    bas.SetFont("c" t.vurgu)
    EkrandaGoster(g, "w468")
    o := {}
    o.DefineProp("Yaz", {Call: Yaz})
    o.DefineProp("Kapat", {Call: Kapat})
    return o

    Yaz(this, metin, deger := -1) {
        durum.Value := metin
        if deger >= 0
            cubuk.Value := deger
    }
    Kapat(this) {
        try g.Destroy()
    }
}

; ---------- uygula ----------
GuncellemeUygula(surum, dosyalar, ad := "") {
    gecici := A_Temp "\ks_guncelleme_" A_TickCount
    yedek := A_ScriptDir "\yedek\guncelleme_oncesi_" RegExReplace(YerelSurum(), "[^\w.]", "_") "_" FormatTime(, "yyyy-MM-dd_HH-mm")
    toplam := dosyalar.Length
    ip := GuncellemeIlerleme(toplam * 2)
    ; 1) hepsini indir (biri bile inmezse dur, hiçbir şey değişmesin)
    liste := []
    try {
        DirCreate(gecici)
        for n, yol in dosyalar {
            ip.Yaz("Dosyalar indiriliyor…  (" n " / " toplam ")", n - 1)
            if GuncellemeKorunanMi(yol) {
                Log("UYARI", "Güncelleştirme: korunan dosya atlandı: " yol)
                continue
            }
            govde := GuncellemeIste(GuncellemeAdres(yol), true)
            boyut := 0
            try boyut := govde.MaxIndex() + 1
            if boyut < 1
                throw Error("boş indi: " yol)
            hedefGecici := gecici "\" StrReplace(yol, "/", "\")
            SplitPath(hedefGecici, , &klasor)
            DirCreate(klasor)
            st := ComObject("ADODB.Stream")
            st.Type := 1, st.Open(), st.Write(govde), st.SaveToFile(hedefGecici, 2), st.Close()
            liste.Push([yol, hedefGecici])
        }
    } catch as e {
        ip.Kapat()
        Log("HATA", "Güncelleştirme indirilemedi: " e.Message)
        try DirDelete(gecici, true)
        Bildir("Güncelleştirme indirilemedi", "Hiçbir dosya değiştirilmedi; program olduğu gibi çalışmaya devam ediyor.`n`nAyrıntı: " e.Message, "hata", "Güncelleştirme")
        return
    }
    ; 2) eskileri yedekle, 3) yenileri koy (sorun çıkarsa yedekten geri al)
    konan := []
    try {
        for n, o in liste {
            ip.Yaz("Dosyalar yerleştiriliyor…  (" n " / " liste.Length ")", toplam + n)
            hedef := A_ScriptDir "\" StrReplace(o[1], "/", "\")
            SplitPath(hedef, , &klasor)
            DirCreate(klasor)
            if FileExist(hedef) {
                y := yedek "\" StrReplace(o[1], "/", "\")
                SplitPath(y, , &yk)
                DirCreate(yk)
                FileCopy(hedef, y, true)
            }
            FileCopy(o[2], hedef, true)
            konan.Push(o[1])
        }
        FileOpen(A_ScriptDir "\surum.txt", "w", "UTF-8-RAW").Write(surum)
        if ad != ""                                    ; genel sürüm adı (dosya listesinde unutulsa da yazılsın)
            FileOpen(A_ScriptDir "\surum_adi.txt", "w", "UTF-8-RAW").Write(LTrim(ad, "vV"))
    } catch as e {
        ip.Kapat()
        Log("HATA", "Güncelleştirme yazılamadı, geri alınıyor: " e.Message)
        for yol in konan {
            y := yedek "\" StrReplace(yol, "/", "\")
            if FileExist(y)
                try FileCopy(y, A_ScriptDir "\" StrReplace(yol, "/", "\"), true)
        }
        try DirDelete(gecici, true)
        Bildir("Güncelleştirme tamamlanamadı", "Değiştirilen dosyalar eski hâline döndürüldü; program olduğu gibi çalışmaya devam ediyor.`n`nAyrıntı: " e.Message, "hata", "Güncelleştirme")
        return
    }
    try DirDelete(gecici, true)
    Log("BILGI", "Güncelleştirildi: " surum " (" konan.Length " dosya). Eski dosyalar: " yedek)
    ip.Yaz("Tamamlandı. Program yeniden başlatılıyor…", toplam * 2)
    try FileOpen(GuncellemeSonrasiAcDosyasi(), "w").Write("1")   ; yeniden açılınca pencere + bilgi gelsin
    Sleep(1000)
    Reload()
}
