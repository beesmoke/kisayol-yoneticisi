; ============================================================
;  guncelle.ahk  -  GitHub'dan otomatik güncelleme
;
;  GitHub deposunda (repo) programın dosyaları + "guncelleme.txt" durur:
;      surum=2026.12.24.1
;      dosya=Kısayol.ahk
;      dosya=lib/arayuz.ahk
;      ...
;  Program açılınca (ve 3 saatte bir) guncelleme.txt'ye bakar. Sürüm, bilgisayardaki
;  surum.txt'den yeniyse "Yeni güncelleme var" penceresi çıkar; "Şimdi güncelle" denince:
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
    Log("BILGI", "Güncelleme sonrası açıldı: " (ad != "" ? ad " / " : "") surum)
    Bildir("Program güncellendi", "Kullandığın sürüm: " (ad != "" ? ad "   (" surum ")" : surum)
        . (kisa != "" ? "`n`nYenilikler:`n" RTrim(kisa, "`n") : ""), "tamam", "Güncelleme tamamlandı")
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
; üstteki «🔄 Güncelleme» düğmesi: elle denetle (sonucu her zaman söyler)
GuncellemeElle() {
    static calisiyor := false
    if calisiyor
        return
    calisiyor := true
    GuncelleButonYazi("⏳  Denetleniyor…")
    try GuncellemeDenetle(false)
    calisiyor := false
    GuncelleButonYazi()
}

; yeni sürüm bulundu ama henüz yüklenmedi mi (düğme yeşil görünür)
GuncellemeBekliyor(deger := "") {
    static bekliyor := false
    if deger != ""
        bekliyor := deger
    return bekliyor
}

GuncelleButonYazi(yazi := "") {
    global btnGuncelle
    if !IsSet(btnGuncelle)
        return
    try {
        btnGuncelle.Text := yazi != "" ? yazi : GuncellemeBekliyor() ? "⬆  Güncelleme var!" : "🔄  Güncelleme"
        SekmeRenkle()
    }
}

GuncellemeDenetle(sessiz := true, *) {
    static sorulan := ""                               ; bu oturumda "Sonra" denen sürüm tekrar sorulmaz
    kaynak := GuncellemeKaynagi()
    if kaynak = "" {
        if !sessiz
            Bildir("Güncelleme ayarlı değil", "Güncellemelerin indirileceği GitHub adresi henüz ayarlanmamış.", "uyari", "Güncelleme")
        return
    }
    kaynak := GuncellemeTaban(GuncellemeTazeKaynak(kaynak))    ; önbelleğe takılmadan en son yüklenen
    try {
        metin := GuncellemeIste(kaynak "guncelleme.txt")
    } catch as e {
        Log("UYARI", "Güncelleme denetlenemedi: " e.Message)
        if !sessiz
            Bildir("Güncelleme denetlenemedi", "İnternet bağlantını kontrol et.`n`n" e.Message, "uyari", "Güncelleme")
        return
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
        if !sessiz
            Bildir("Güncelleme bilgisi bozuk", "GitHub'daki guncelleme.txt dosyasında sürüm ya da dosya listesi yok.", "uyari", "Güncelleme")
        return
    }
    yerel := YerelSurum()
    if !SurumYeniMi(surum, yerel) {
        GuncellemeBekliyor(false), GuncelleButonYazi()
        if !sessiz
            Bildir("Program güncel", "Kullandığın sürüm: " (ProgramSurumAdi() != "" ? ProgramSurumAdi() "   (" yerel ")" : yerel), "tamam", "Güncelleme")
        return
    }
    GuncellemeBekliyor(true), GuncelleButonYazi()     ; düğmede «Güncelleme var!» yazsın
    if sessiz {
        ; arka plan denetimi: sohbetin ortasında pencere açıp yazdığın şeyi (Enter) kapmasın diye
        ; sadece Windows bildirimi gösterilir (her yeni sürüm için bir kez); yüklemek için düğmeye basılır
        if sorulan != surum {
            sorulan := surum
            TrayTip("Yeni sürüm: " (ad != "" ? "v" LTrim(ad, "vV") : surum) "`nYüklemek için sağ üstteki «⬆ Güncelleme var!» düğmesine bas.", "🔄 Yeni güncelleme var", "Iconi")
            Log("BILGI", "Yeni güncelleme bulundu: " surum)
        }
        return
    }
    sorulan := surum
    notlar := ""
    try notlar := GuncellemeNotlari(GuncellemeIste(GuncellemeAdres("yenilikler.txt")))
    if GuncellemeSor(ad != "" ? "v" LTrim(ad, "vV") : surum, ProgramSurumAdi() != "" ? ProgramSurumAdi() : yerel, notlar)
        GuncellemeUygula(surum, dosyalar, ad)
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

; "Yeni güncelleme var" penceresi -> true = şimdi güncelle
GuncellemeSor(surum, yerel, notlar) {
    sonuc := {v: false}
    g := Gui("+AlwaysOnTop -MinimizeBox", "Güncelleme")
    g.MarginX := 20, g.MarginY := 16
    g.SetFont("s14 bold", "Segoe UI")
    TemaBaslik(g.Add("Text", "w520", "🔄  Yeni güncelleme var"))
    g.SetFont("s9 norm")
    TemaSoluk(g.Add("Text", "w520 y+2", "Yeni sürüm: " surum "     •     Senin sürümün: " yerel))
    if notlar != "" {
        g.SetFont("s10 bold")
        g.Add("Text", "w520 y+14", "Yenilikler")
        g.SetFont("s10 norm")
        g.Add("Text", "w520 y+4", notlar)
    }
    g.SetFont("s9 norm")
    TemaSoluk(g.Add("Text", "w520 y+14", "Kısayolların, ayarların ve notların değişmez. Eski dosyalar yedek klasörüne alınır, program kendini yeniden başlatır."))
    g.SetFont("s10 bold")
    bt := g.Add("Button", "x" (20 + 520 - 286) " y+16 w160 h34 Default", "⬇  Yükle")
    g.SetFont("s10 norm")
    sn := g.Add("Button", "x+8 w118 h34", "İptal")
    evet(*) {
        sonuc.v := true
        g.Destroy()
    }
    bt.OnEvent("Click", evet)
    sn.OnEvent("Click", (*) => g.Destroy())
    g.OnEvent("Escape", (*) => g.Destroy())
    g.OnEvent("Close", (*) => g.Destroy())
    TemaUygula(g)
    try PencereSimgesi(g)
    h := g.Hwnd
    EkrandaGoster(g, "AutoSize")
    WinWaitClose("ahk_id " h)
    return sonuc.v
}

; ---------- uygula ----------
GuncellemeUygula(surum, dosyalar, ad := "") {
    gecici := A_Temp "\ks_guncelleme_" A_TickCount
    yedek := A_ScriptDir "\yedek\guncelleme_oncesi_" RegExReplace(YerelSurum(), "[^\w.]", "_") "_" FormatTime(, "yyyy-MM-dd_HH-mm")
    TrayTip("Güncelleme indiriliyor…", "Kısayol Yöneticisi")
    ; 1) hepsini indir (biri bile inmezse dur, hiçbir şey değişmesin)
    liste := []
    try {
        DirCreate(gecici)
        for yol in dosyalar {
            if GuncellemeKorunanMi(yol) {
                Log("UYARI", "Güncelleme: korunan dosya atlandı: " yol)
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
        Log("HATA", "Güncelleme indirilemedi: " e.Message)
        try DirDelete(gecici, true)
        Bildir("Güncelleme indirilemedi", "Hiçbir dosya değiştirilmedi.`n`n" e.Message, "hata", "Güncelleme")
        return
    }
    ; 2) eskileri yedekle, 3) yenileri koy (sorun çıkarsa yedekten geri al)
    konan := []
    try {
        for o in liste {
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
        Log("HATA", "Güncelleme yazılamadı, geri alınıyor: " e.Message)
        for yol in konan {
            y := yedek "\" StrReplace(yol, "/", "\")
            if FileExist(y)
                try FileCopy(y, A_ScriptDir "\" StrReplace(yol, "/", "\"), true)
        }
        try DirDelete(gecici, true)
        Bildir("Güncelleme yapılamadı", "Dosyalar eski hâline döndürüldü.`n`n" e.Message, "hata", "Güncelleme")
        return
    }
    try DirDelete(gecici, true)
    Log("BILGI", "Güncellendi: " surum " (" konan.Length " dosya). Eski dosyalar: " yedek)
    TrayTip("Sürüm " surum " yüklendi, program yeniden başlıyor.", "Güncelleme tamam")
    try FileOpen(GuncellemeSonrasiAcDosyasi(), "w").Write("1")   ; yeniden açılınca pencere görünsün
    Sleep(1200)
    Reload()
}
