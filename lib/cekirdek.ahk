; ============================================================
;  cekirdek.ahk  -  kısayollar, menü, yapıştırma, kodlar,
;                   ayarlar, günlük, yedek, içe aktarma
;  (Kısayol.ahk tarafından #Include ile yüklenir)
; ============================================================

; ---------- genel değişkenler (Kısayol.ahk başlarken GloballeriKur çağırır) ----------
GloballeriKur() {
    global Gruplar    := []      ; [{ad:"Win+A", hk:"<#a", ogeler:[{sep, etiket, metin}, ...]}, ...]
    global HkMap      := Map()   ; "<#a" -> grup
    global Kayitli    := []
    global SonDegisim := ""
    global Kirli      := false
    global Yukleniyor := false
    global Satirlar   := []
    global SeciliOge  := ""
    global SeciliGrup := ""
    global IpucuMap   := Map()
    global AYAR       := {}
    global AyarMenu   := "", YontemMenu := ""
    global SeciliYol  := ""      ; Mesaj Yöneticisi'nde açık klasör
    global TvMap      := Map()   ; ağaç düğümü -> {g, yol}
    global AgacYukleniyor := false
    global CizimMap   := Map()   ; özel çizilen menü satırları
    global UykuBaslamaZamani := 0
    global UykuKalan := 0
    global UykuIlkTik := false
    global DeneEskiSes := ""
    global UykuAyarAcik := false, UykuAyarHwnd := Map(), UykuGb := "", UykuGbBoy := [0, 0], UykuAyarBtn := ""
    global GuvK := "", GuvHttp := "", GuvHazir := false, GuvResimDosya := "", GuvHwnd := Map(), BtkHwnd := Map(), AdminSorgu := 1, AdminSorguSekme := []
    global BtkK := "", BtkHttp := "", BtkHazir := false, BtkResimDosya := ""
    global BtkMesgul := false, GuvMesgul := false, BtkCurl := false   ; kod alınıyor mu / BTK curl ile mi çalışıyor
    global CubukG := "", CubukDugmeler := Map(), CubukIpucuSon := 0
    global LinkFiltre := "Link", LinkPanelAcik := false, LinkHwnd := Map(), LinkBtn := "", LinkUstNormal := 0, LinkBtnY := 0, NotSatirlari := [], SonHedef := 0, SonUyeAdi := "", SonPanoMetni := ""
    global AdminSag := Map(), AdminSagUst := 94, AdminSolAlt := 700
    global PanoYedek := "", PanoBekliyor := false
    global AdminAcik := true       ; admin paneli hep açık (kilit yok)
    global TemaAtla := Map(), TemaSolukMap := Map(), TemaBaslikMap := Map()
    global GeriYigin := [], IleriYigin := []     ; Mesaj Yöneticisi geri al / yinele
    global SonYazma := 0, SonYazilan := ""
    global UykuYukleniyor := false
}

; ============================================================
;  AYARLAR
; ============================================================
AyarYukle() {
    global AYAR
    Oku(k, v) => IniRead(AYAR_DOSYASI, "Ayar", k, v)
    Sayi(v, d) => IsNumber(v) ? Integer(v) : d
    AYAR := {}
    AYAR.Dogrudan   := Oku("TekMesajDogrudan", "1") = "1"
    AYAR.MenuEtiket := Oku("MenudeEtiket", "1") = "1"
    AYAR.Ipucu      := Oku("MenudeIpucu", "1") = "1"
    AYAR.PanoGeri   := Oku("PanoGeriYukle", "1") = "1"
    AYAR.SonPano    := Oku("SonMesajPanoda", "1") = "1"      ; son gönderilen mesaj panoda (Ctrl+V) kalsın
    AYAR.UyeAdi     := Oku("UyeAdiOtomatik", "1") = "1"     ; %isim% -> LiveChat'ten üyenin adı
    AYAR.UykuYontem := Oku("UykuYontem", "sayfa") = "ocr" ? "ocr" : "sayfa"   ; uyku modu: sayfadan oku / ekran (OCR)
    AYAR.SayacSinir   := 240                                     ; LiveChat sayacı: süre sınırı sabit 4:00
    AYAR.SayacKirmizi := Sayi(Oku("SayacKirmiziSn", "120"), 120) ; kırmızıya döndüğü an (sn)
    if AYAR.SayacKirmizi >= AYAR.SayacSinir || AYAR.SayacKirmizi < 30
        AYAR.SayacKirmizi := 120
    AYAR.SayacTon     := Oku("SayacSesTon", "orta")                ; uyarı sesi (SayacSesTonlari)
    AYAR.SayacSeviye  := Min(100, Max(5, Sayi(Oku("SayacSesSeviye", "40"), 40)))
    AYAR.Imlec      := Oku("MenuImlecte", "0") = "1"
    AYAR.Yontem     := Oku("YapistirmaYontemi", "ctrlv")
    AYAR.Bekleme    := Sayi(Oku("BeklemeMs", "150"), 150)
    AYAR.Onizleme   := Sayi(Oku("OnizlemeUzunluk", "75"), 75)
    AYAR.Yonetici   := Oku("YoneticiModu", "0") = "1"
    AYAR.Uyku       := Oku("UykuModu", "0") = "1"
    AYAR.OzelCizim  := Oku("MenudeOzelCizim", "1") = "1"
    ; numaralar artık varsayılan olarak kapalı (bir kereliğine eski ayarı da kapatır)
    if Oku("NumaraKaldirildi", "0") != "1" {
        AyarYaz("MenudeNumara", 0)
        AyarYaz("NumaraKaldirildi", 1)
    }
    AYAR.Numara     := Oku("MenudeNumara", "0") = "1"
    AYAR.Tema       := Oku("Tema", "Açık")
    AYAR.KisayolKapali := Oku("KisayollarKapali", "0") = "1"
    AYAR.AyracKalin := Min(12, Max(1, Sayi(Oku("AyracKalinlik", "4"), 4)))   ; menüdeki ayraç çizgisi (px)
    CubukAyarYukle()                ; ekrandaki kısayol çubuğu
}

AyarYaz(anahtar, deger) {
    try IniWrite(deger, AYAR_DOSYASI, "Ayar", anahtar)
    catch as e
        Log("HATA", "Ayar yazılamadı: " anahtar " (" e.Message ")")
}

; açık/kapalı ayarlar: [özellik, ini anahtarı, menü yazısı]
AcKapaAyarlar() => [
    ["Dogrudan",   "TekMesajDogrudan", "Tek mesajlı kısayolda menü açmadan yapıştır"],
    ["MenuEtiket", "MenudeEtiket",     "Menüde etiketi göster (etiket yoksa mesaj görünür)"],
    ["Ipucu",      "MenudeIpucu",      "Menüde mesajın tamamını ipucu olarak göster"],
    ["PanoGeri",   "PanoGeriYukle",    "Yapıştırdıktan sonra eski panoyu geri yükle"],
    ["SonPano",    "SonMesajPanoda",   "Son gönderilen mesaj panoda kalsın (Ctrl+V ile başka üyeye de yapıştır)"],
    ["Imlec",      "MenuImlecte",      "Menüyü fare yerine yazı imlecinin yanında aç"],
    ["Numara",     "MenudeNumara",     "Menüde 1) 2) 3) numaralarını göster"],
    ["OzelCizim",  "MenudeOzelCizim",  "Renkli mesajların satırını boya, ayraçları kalın çiz"]
]

YontemListesi() => [
    ["ctrlv",    "Ctrl+V ile yapıştır (önerilen)"],
    ["shiftins", "Shift+Insert ile yapıştır"],
    ["yaz",      "Harf harf yaz (yapıştırmayı engelleyen yerler için)"]
]

TepsiMenusuKur() {
    global AyarMenu, YontemMenu
    tm := A_TrayMenu
    tm.Delete()
    tm.Add("Kısayol Yöneticisi", (*) => YoneticiAc())
    tm.Add("Not defteri  (Ctrl+Win+N)", (*) => NotDefteriAc())
    tm.Add("⏱ LiveChat sayacını başlat", LiveChatSayacBaslat)
    tm.Add("📜 Açık sohbeti oku (Geçmiş - henüz tamamlanmadı)", GecmisOku)
    tm.Add("Kısayol çubuğu", (*) => CubukAcKapa())
    if AYAR.Cubuk
        tm.Check("Kısayol çubuğu")
    tm.Add("mesajlar.txt'yi Not Defteri'nde aç", (*) => Run('notepad.exe "' MESAJ_DOSYASI '"'))
    tm.Add()

    AyarMenu := Menu()
    for a in AcKapaAyarlar()
        AyarMenu.Add(a[3], AyarDegistir.Bind(a[1], a[2]))
    AyarMenu.Add()
    YontemMenu := Menu()
    for y in YontemListesi()
        YontemMenu.Add(y[2], YontemSec.Bind(y[1]))
    AyarMenu.Add("Yapıştırma yöntemi", YontemMenu)
    AyarMenu.Add("Yapıştırma bekleme süresini değiştir...", (*) => BeklemeDegistir())
    AyarMenu.Add("Menüde görünen karakter sayısını değiştir...", (*) => OnizlemeDegistir())
    AyarMenu.Add()
    AyarMenu.Add("Windows açılınca otomatik başlat", (*) => BaslangicDegistir())
    AyarMenu.Add("Yönetici olarak çalıştır", (*) => YoneticiDegistir())
    tm.Add("⚙ Ayarlar", (*) => AyarlarAc())
    tm.Add("🔒 Admin paneli", (*) => AdminAc())
    tm.Add("Hızlı ayarlar", AyarMenu)

    IceMenu := Menu()
    IceMenu.Add("QuickTextPaste .ini dosyasından...", (*) => QtpIceAktar("dosya"))
    IceMenu.Add("Panodaki QuickTextPaste metninden", (*) => QtpIceAktar("pano"))
    tm.Add("İçe aktar", IceMenu)
    tm.Add("⟳ Güncelleştirmeleri denetle", (*) => GuncellemeElle())
    tm.Add("Yedek klasörünü aç", (*) => YedekKlasoruAc())
    tm.Add("Hata günlüğü", (*) => LogGoster())
    tm.Add()
    tm.Add("Duraklat / Devam", (*) => DuraklatDegistir())
    tm.Add("Yeniden başlat", (*) => Reload())
    tm.Add("Çıkış", (*) => ExitApp())
    tm.Default := "Kısayol Yöneticisi"
    A_IconTip := "Kısayol Yöneticisi"
    AyarMenuGuncelle()
}

AyarMenuGuncelle() {
    for a in AcKapaAyarlar()
        Isaretle(AyarMenu, a[3], AYAR.%a[1]%)
    for y in YontemListesi()
        Isaretle(YontemMenu, y[2], AYAR.Yontem = y[1])
    Isaretle(AyarMenu, "Windows açılınca otomatik başlat", FileExist(BaslangicKisayolu()) != "")
    Isaretle(AyarMenu, "Yönetici olarak çalıştır", AYAR.Yonetici)
}

Isaretle(m, ad, acik) {
    if acik
        m.Check(ad)
    else
        m.Uncheck(ad)
}

AyarDegistir(ozellik, anahtar, *) {
    AYAR.%ozellik% := !AYAR.%ozellik%
    AyarYaz(anahtar, AYAR.%ozellik% ? 1 : 0)
    AyarMenuGuncelle()
}

YontemSec(yontem, *) {
    AYAR.Yontem := yontem
    AyarYaz("YapistirmaYontemi", yontem)
    AyarMenuGuncelle()
}

BeklemeDegistir() {
    r := TemaliGiris("Yapıştırmadan sonra kaç milisaniye beklensin?`n(Yavaş programlarda mesaj yarım gidiyorsa artır. Normal: 150)"
                , "Bekleme süresi", AYAR.Bekleme, 340)
    if r.Result = "OK" && IsNumber(r.Value) {
        AYAR.Bekleme := Integer(r.Value)
        AyarYaz("BeklemeMs", AYAR.Bekleme)
    }
}

OnizlemeDegistir() {
    r := TemaliGiris("Menüde mesajın kaç karakteri görünsün? (Normal: 75)", "Menü genişliği", AYAR.Onizleme, 320)
    if r.Result = "OK" && IsNumber(r.Value) {
        AYAR.Onizleme := Max(20, Integer(r.Value))
        AyarYaz("OnizlemeUzunluk", AYAR.Onizleme)
    }
}

BaslangicKisayolu() => A_Startup "\Kısayol.lnk"

BaslangicDegistir() {
    try {
        if FileExist(BaslangicKisayolu()) {
            FileDelete(BaslangicKisayolu())
            TrayTip("Windows açılışında artık başlamayacak.", "Kısayol")
        } else {
            FileCreateShortcut(A_ScriptFullPath, BaslangicKisayolu(), A_ScriptDir, , "Kısayol - hazır mesajlar")
            TrayTip("Windows açılınca otomatik başlayacak.", "Kısayol")
        }
    } catch as e
        Log("HATA", "Başlangıç kısayolu: " e.Message)
    AyarMenuGuncelle()
}

YoneticiDegistir() {
    AYAR.Yonetici := !AYAR.Yonetici
    AyarYaz("YoneticiModu", AYAR.Yonetici ? 1 : 0)
    AyarMenuGuncelle()
    if MsgBox("Ayar kaydedildi. Program şimdi yeniden başlatılsın mı?", "Yönetici modu", "YesNo Iconi") = "Yes"
        Reload()
}

DuraklatDegistir() {
    Suspend(-1)
    TrayTip(A_IsSuspended ? "Kısayollar durduruldu" : "Kısayollar açık", "Kısayol")
}

YedekKlasoruAc() {
    DirCreate(YEDEK_KLASORU)
    Run(YEDEK_KLASORU)
}

; ============================================================
;  GÜNLÜK (hatalar.log)
; ============================================================
Log(seviye, mesaj) {
    try {
        if FileExist(LOG_DOSYASI) && FileGetSize(LOG_DOSYASI) > 1024 * 1024
            FileMove(LOG_DOSYASI, A_ScriptDir "\hatalar_eski.log", 1)
        FileAppend(FormatTime(, "yyyy-MM-dd HH:mm:ss") "  [" seviye "]  " mesaj "`n", LOG_DOSYASI, "UTF-8")
    }
}

HataYakala(e, mod) {
    dosya := RegExReplace(e.File, ".*\\")
    Log("HATA", e.Message . (e.Extra != "" ? "  (" e.Extra ")" : "") "  |  " e.What "  |  " dosya " satır " e.Line)
    TrayTip("Bir hata oluştu, hatalar.log'a kaydedildi.`nTepsi menüsü › Hata günlüğü", "Kısayol", "Iconx")
    return 1        ; hata penceresi gösterme, kaydet ve devam et
}

; ============================================================
;  DOSYA OKUMA / YAZMA / YEDEK
; ============================================================
DosyaOku(yol) {
    f := FileOpen(yol, "r", "UTF-8")      ; BOM varsa (UTF-16 vb.) otomatik algılar
    s := f.Read()
    f.Close()
    return s
}

DosyaYukle(haberVer) {
    global Gruplar, SonDegisim, Kirli, GeriYigin, IleriYigin
    if !FileExist(MESAJ_DOSYASI) {
        Log("HATA", "mesajlar.txt bulunamadı")
        MsgBox("mesajlar.txt bulunamadı:`n" MESAJ_DOSYASI, "Kısayol", "Icon!")
        return
    }
    sonuc := MetinCoz(DosyaOku(MESAJ_DOSYASI))
    yeni := sonuc.gruplar, hatalar := sonuc.hatalar
    GeriYigin := [], IleriYigin := []               ; dosyadan yüklenince geri alma geçmişi sıfırlanır

    Gruplar := yeni
    KisayollariKaydet()
    SonDegisim := DosyaDamgasi()
    Kirli := false
    Log("BILGI", MesajSayisi() " mesaj, " Gruplar.Length " kısayol yüklendi")
    if onarilan := AyraclariOnar() {
        Log("BILGI", onarilan " ayraç ait olduğu klasöre geri kondu")
        DosyaKaydet()
    }
    if hatalar != "" {
        Log("UYARI", Trim(hatalar, "`n"))
        MsgBox(hatalar, "Kısayol - uyarı", "Icon!")
    }
    if haberVer
        TrayTip(MesajSayisi() " mesaj yüklendi.", "Kısayol")
}

; mesajlar.txt biçimindeki metni gruplara çevirir (dosya yükleme + geri alma)
MetinCoz(icerik) {
    icerik := StrReplace(icerik, "`r`n", "`n")
    yeni := [], g := "", oge := "", hatalar := ""

    for satir in StrSplit(icerik, "`n") {
        if RegExMatch(satir, "^\[(.+)\]\s*$", &m) {
            OgeBitir(&oge, g)
            ad := Trim(m[1]), hk := KisayolCevir(ad)
            if (hk = "") {
                hatalar .= "Anlaşılamayan kısayol: [" ad "]`n"
                g := ""
                continue
            }
            g := ""
            for x in yeni
                if (x.hk = hk)
                    g := x
            if !IsObject(g) {
                g := {ad: ad, hk: hk, ogeler: []}
                yeni.Push(g)
            }
        } else if !IsObject(g) {
            continue
        } else if RegExMatch(satir, "^>>(?:#([0-9A-Fa-f]{6}))?\s?(.*)$", &m) {
            OgeBitir(&oge, g)
            oge := {sep: false, etiket: Trim(m[2]), metin: "", bos: true, renk: StrUpper(m[1])}
        } else if RegExMatch(satir, "^-{4,}\s*(.*)$", &m) {
            OgeBitir(&oge, g)
            g.ogeler.Push({sep: true, etiket: Trim(m[1]), metin: ""})
        } else if IsObject(oge) {
            oge.metin .= (oge.bos ? "" : "`n") satir
            oge.bos := false
        }
    }
    OgeBitir(&oge, g)
    return {gruplar: yeni, hatalar: hatalar}
}

OgeBitir(&oge, g) {
    if IsObject(oge) && IsObject(g) {
        oge.metin := RTrim(oge.metin, " `t`n")
        if oge.metin != ""
            g.ogeler.Push({sep: false, etiket: oge.etiket, metin: oge.metin, renk: oge.renk})
    }
    oge := ""
}

Serilestir(gruplar) {
    s := "; ============================================================`n"
       . "; MESAJLAR - Kısayol.ahk bu dosyayı okur`n"
       . "; ------------------------------------------------------------`n"
       . "; [Win+A]            -> yeni grup (o tuşa basınca açılacak menü)`n"
       . "; >> etiket          -> yeni mesaj. Etiket menüde görünen addır (isteğe bağlı)`n"
       . ";                       'klasör/ad' yazarsan alt menü oluşur`n"
       . ";                       altındaki satırlar mesajın kendisidir`n"
       . ";  >>#FFF2A8 etiket  -> # ile başlayan 6 hane: mesajın menüdeki renk kutusu`n"
       . "; ----               -> menüde ayraç çizgisi ('---- klasör' alt menüde ayraç)`n"
       . "; ============================================================`n`n"
    for g in gruplar {
        s .= "[" g.ad "]`n"
        for o in g.ogeler {
            if o.sep
                s .= "----" (o.etiket != "" ? " " o.etiket : "") "`n"
            else
                s .= ">>" (Renk(o) != "" ? "#" o.renk : "") (o.etiket != "" ? " " o.etiket : "") "`n" o.metin "`n"
        }
        s .= "`n"
    }
    return s
}

DosyaYaz(yol, metin) {
    f := FileOpen(yol, "w", "UTF-8")
    f.Write(StrReplace(metin, "`n", "`r`n"))
    f.Close()
}

Yedekle() {
    if !FileExist(MESAJ_DOSYASI)
        return
    try {
        DirCreate(YEDEK_KLASORU)
        FileCopy(MESAJ_DOSYASI, YEDEK_KLASORU "\mesajlar_" FormatTime(, "yyyy-MM-dd_HH-mm-ss") ".txt", 1)
        liste := ""
        Loop Files YEDEK_KLASORU "\mesajlar_*.txt"
            liste .= A_LoopFileFullPath "`n"
        dosyalar := StrSplit(Sort(Trim(liste, "`n")), "`n")
        while dosyalar.Length > 20
            FileDelete(dosyalar.RemoveAt(1))
    } catch as e
        Log("HATA", "Yedek alınamadı: " e.Message)
}

DosyaKaydet() {
    global SonDegisim, Kirli
    Yedekle()
    try DosyaYaz(MESAJ_DOSYASI, Serilestir(Gruplar))
    catch as e {
        Log("HATA", "mesajlar.txt kaydedilemedi: " e.Message)
        MsgBox("Kaydedilemedi:`n" e.Message, "Kısayol", "Icon!")
        return false
    }
    SonDegisim := DosyaDamgasi()
    Kirli := false
    Log("BILGI", "Kaydedildi (" MesajSayisi() " mesaj)")
    try CubukRenkGuncelle()
    try BaslikGuncelle()
    try SB.SetText("  Kaydedildi  (" FormatTime(, "HH:mm:ss") ")  —  önceki hâli yedek klasöründe")
    return true
}

DosyaDamgasi() => FileExist(MESAJ_DOSYASI) ? FileGetTime(MESAJ_DOSYASI, "M") FileGetSize(MESAJ_DOSYASI) : ""

DosyaKontrol() {
    if Kirli
        return
    if DosyaDamgasi() != SonDegisim {
        DosyaYukle(true)
        if WinExist("ahk_id " G.Hwnd)
            GrupListesiDoldur(1)
    }
}

; QuickTextPaste gibi sayar: ayraçlar da birer satır
MesajSayisi() {
    n := 0
    for g in Gruplar
        if !NotMu(g)                     ; notlar mesaj sayısına girmez
            n += g.ogeler.Length
    return n
}

NotMu(g) => SubStr(g.hk, 1, 4) = "not_"
NotAdi(g) => RegExReplace(g.ad, "i)^Not\s*\+\s*")

; ============================================================
;  KISAYOLLAR
;  Yazım örnekleri:  Win+A  RWin+1  Ctrl+Alt+K  AltGr+N  Ctrl+Shift+F5
;                    F9   Fare-Sol+D  Fare-Orta+X  Fare-Sağ+Q
;  QuickTextPaste yazımı da kabul edilir:  L-Win+A  R-Win+A  L-Mouse+D
; ============================================================
KisayolCevir(yazi) {
    yazi := Trim(yazi)
    ; ekrandaki kısayol çubuğunun düğmeleri: [Çubuk+A] ... (klavye kısayolu değil)
    if RegExMatch(yazi, "i)^(?:Çubuk|Cubuk)\s*\+\s*([A-Za-z0-9])$", &m)
        return "cubuk_" StrLower(m[1])
    ; notlar: [Not+Futbol] ... (kısayol tuşu yok, Notlar bölmesinde durur, Ara ile bulunur)
    if RegExMatch(yazi, "i)^Not\s*\+\s*(.+)$", &m)
        return "not_" StrLower(Trim(m[1]))
    ; fare tuşu + klavye tuşu
    if RegExMatch(yazi, "i)^(?:Fare-?(Sol|Orta|Sağ|Sag)|([LMR])-Mouse)\s*\+\s*(.+)$", &m) {
        b := StrLower(m[1] != "" ? m[1] : m[2])
        dugme := (b = "sol" || b = "l") ? "LButton" : (b = "orta" || b = "m") ? "MButton" : "RButton"
        tus := Trim(m[3])
        if GetKeyName(tus) = "" || InStr(tus, "+")
            return ""
        return "~" dugme " & " StrLower(tus)
    }
    parcalar := StrSplit(yazi, "+")
    tus := Trim(parcalar.Pop())
    if tus = "" || GetKeyName(tus) = ""
        return ""
    on := ""
    for p in parcalar {
        switch Trim(p), false {
            case "Win", "LWin", "L-Win": on .= "<#"
            case "RWin", "R-Win":        on .= ">#"
            case "Ctrl", "Control", "Ctl": on .= "^"
            case "Alt":                  on .= "!"
            case "Shift":                on .= "+"
            case "AltGr":                on .= "<^>!"
            default: return ""
        }
    }
    ; tek başına harf/rakam kısayol yapılamaz (yazı yazmayı bozar), F tuşları olabilir
    if on = "" && !RegExMatch(tus, "i)^F([1-9]|1\d|2[0-4])$")
        return ""
    return on StrLower(tus)
}

; Windows'un kendi Win+ kısayolları (uyarı için)
WindowsKisayolu(hk) {
    static wk := Map("d", "Masaüstünü göster", "e", "Dosya Gezgini", "l", "Bilgisayarı kilitle", "r", "Çalıştır"
        , "v", "Pano geçmişi", "i", "Windows Ayarları", "m", "Tümünü küçült", "a", "Hızlı ayarlar"
        , "x", "Hızlı bağlantı menüsü", "s", "Arama", "g", "Oyun çubuğu", "h", "Sesle yazma", "c", "Copilot"
        , "n", "Bildirimler", "k", "Yayınla", "p", "Yansıt", "u", "Erişilebilirlik", "w", "Pencere öğeleri"
        , "z", "Ek düzenler", "b", "Bildirim alanı", "t", "Görev çubuğu", "o", "Döndürme kilidi", "tab", "Görev görünümü")
    if RegExMatch(hk, "^[<>]#(\w+)$", &m) && wk.Has(m[1])
        return wk[m[1]]
    return ""
}

; ---------- Win+G: Windows oyun çubuğu (Xbox Game Bar) çakışması ----------
; Oyun çubuğu Win+G'yi AutoHotkey'den önce yakalayabiliyor. Explorer'ın "DisabledHotkeys"
; ayarına G eklenip oyun kaydı kapatılınca Windows'un kendi Win+G'si devre dışı kalır.
WIN_GELISMIS() => "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"

WinGEngelliMi() {
    try v := RegRead(WIN_GELISMIS(), "DisabledHotkeys")
    catch
        v := ""
    return InStr(v, "G", true) > 0
}

WinGEngelle(explorerYenile := false) {
    try v := RegRead(WIN_GELISMIS(), "DisabledHotkeys")
    catch
        v := ""
    if !InStr(v, "G", true)
        RegWrite(v "G", "REG_SZ", WIN_GELISMIS(), "DisabledHotkeys")
    try RegWrite(0, "REG_DWORD", "HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR", "AppCaptureEnabled")
    try RegWrite(0, "REG_DWORD", "HKCU\System\GameConfigStore", "GameDVR_Enabled")
    Log("BILGI", "Win+G: Windows oyun çubuğu kısayolu kapatıldı")
    if explorerYenile {                    ; ayarın hemen geçerli olması için görev çubuğunu yenile
        RunWait("taskkill.exe /f /im explorer.exe", , "Hide")
        Sleep(700)
        Run("explorer.exe")
    }
}

; açılışta: Win+G kısayolun varsa ve Windows'unki hâlâ açıksa kapat
WinGKontrol() {
    if !HkMap.Has("<#g") || WinGEngelliMi()
        return
    try {
        WinGEngelle(false)
        TrayTip("Win+G artık oyun çubuğunu açmayacak.`nHemen geçerli olması için: Araçlar › Win+G'yi düzelt", "Kısayol")
    }
}

KisayollariKaydet() {
    global HkMap, Kayitli
    for hk in Kayitli
        try Hotkey(hk, "Off")
    HkMap := Map(), Kayitli := [], hatalar := ""
    for g in Gruplar {
        if HkMap.Has(g.hk)
            continue
        if NotMu(g)                                   ; not: tuş kaydı yok
            continue
        if SubStr(g.hk, 1, 6) = "cubuk_" {          ; çubuk düğmesi: tuş kaydı yok, sadece menü
            HkMap[g.hk] := g
            continue
        }
        if AYAR.KisayolKapali                         ; Ayarlar › Bütün kısayolları devre dışı bırak
            continue
        try {
            Hotkey(g.hk, MenuGoster, "On")
            HkMap[g.hk] := g
            Kayitli.Push(g.hk)
        } catch as e {
            hatalar .= g.ad "`n"
            Log("HATA", "Kısayol kaydedilemedi: " g.ad " (" e.Message ")")
        }
    }
    if hatalar != ""
        MsgBox("Şu kısayollar kaydedilemedi:`n" hatalar "`nAyrıntı: Hata günlüğü", "Kısayol", "Icon!")
    try CubukYenile()                      ; ekrandaki kısayol çubuğu da güncellensin
}

; ============================================================
;  MESAJ MENÜSÜ (alt menüler + ipucu)
; ============================================================
MenuGoster(hk) {
    global IpucuMap, CizimMap
    if !HkMap.Has(hk)
        return
    g := HkMap[hk]
    hedef := WinExist("A")
    mesajlar := []
    for o in g.ogeler
        if !o.sep
            mesajlar.Push(o)
    if !mesajlar.Length
        return

    ; tek mesaj -> menüsüz doğrudan yapıştır (QuickTextPaste gibi)
    if mesajlar.Length = 1 && AYAR.Dogrudan {
        TuslariBekle()
        YapistirMetin(mesajlar[1].metin, hedef)
        return
    }

    IpucuMap := Map(), CizimMap := Map()
    kok := YeniMenuDugumu()
    OneriMenuyeEkle(kok, g, hedef)          ; ör. Win+X: en üstte "🎯 Kayıp yaşayan üyeler için" (oneri.ahk)
    for o in g.ogeler {
        parcalar := (o.etiket != "") ? StrSplit(o.etiket, "/") : []
        ad := (o.sep || !parcalar.Length) ? "" : Trim(parcalar.Pop())
        yol := []
        for p in parcalar
            if Trim(p) != ""
                yol.Push(Trim(p))
        d := MenuDugumuBul(kok, yol)
        if o.sep {
            if !d.sonSep {
                d.m.Add()
                if AYAR.OzelCizim
                    OzelCizimYap(d, {sep: true})
                d.poz++
            }
            d.sonSep := true
            continue
        }
        gorunen := (AYAR.MenuEtiket && ad != "") ? ad : o.metin
        isim := MenuOgeAdi(d, gorunen)
        d.m.Add(isim, YapistirSecim.Bind(o.metin, hedef, g.ad, o.etiket))
        id := DllCall("GetMenuItemID", "Ptr", d.m.Handle, "Int", d.poz, "UInt")
        IpucuMap[d.m.Handle "|" id] := o.metin
        if Renk(o) != "" {
            if AYAR.OzelCizim
                OzelCizimYap(d, {sep: false, renk: o.renk, yazi: (AYAR.Numara ? StrReplace(RegExReplace(isim, "^&", ""), "&&", "&") : Kisalt(gorunen))})
            else
                try d.m.SetIcon(isim, "HBITMAP:*" RenkKutusu(o.renk))
        }
        d.poz++
        d.sonSep := false
    }

    CoordMode("Menu", "Screen"), CoordMode("Caret", "Screen"), CoordMode("Mouse", "Screen")
    if AYAR.Imlec && CaretGetPos(&cx, &cy)
        kok.m.Show(cx, cy + 20)
    else {
        MouseGetPos(&mx, &my)
        kok.m.Show(mx, my)
    }
    ToolTip(, , , 20)
}

YeniMenuDugumu() => {m: Menu(), n: 0, poz: 0, sonSep: true, alt: Map(), adlar: Map()}

MenuDugumuBul(kok, yol) {
    d := kok
    for p in yol {
        if !d.alt.Has(p) {
            yeni := YeniMenuDugumu()
            isim := MenuOgeAdi(d, p)
            d.m.Add(isim, yeni.m)
            try d.m.SetIcon(isim, "shell32.dll", 4)     ; sarı klasör simgesi
            d.poz++
            d.alt[p] := yeni
            d.sonSep := false
        }
        d := d.alt[p]
    }
    return d
}

Kisalt(metin) {
    ad := Trim(RegExReplace(metin, "\s+", " "))
    return StrLen(ad) > AYAR.Onizleme ? SubStr(ad, 1, AYAR.Onizleme) "…" : ad
}

MenuOgeAdi(d, metin) {
    static harfler := "1234567890abcdefghijklmnopqrstuvwxyz"
    d.n++
    ad := StrReplace(Kisalt(metin), "&", "&&")
    if AYAR.Numara
        return ((d.n <= StrLen(harfler)) ? "&" SubStr(harfler, d.n, 1) ")  " : d.n ")  ") ad
    ; numarasız: aynı yazılı iki mesaj karışmasın diye sonuna görünmez karakter eklenir
    while d.adlar.Has(ad)
        ad .= Chr(0x200B)
    d.adlar[ad] := true
    return ad
}

; ------------------------------------------------------------
;  ÖZEL ÇİZİM: renkli mesaj satırları + kalın ayraçlar
;  (Windows menüsünün o satırlarını biz çizeriz: WM_MEASUREITEM / WM_DRAWITEM)
; ------------------------------------------------------------
OzelCizimYap(d, bilgi) {
    static sayac := 0
    sayac++
    CizimMap[sayac] := bilgi
    p := A_PtrSize
    mii := Buffer(p = 8 ? 80 : 48, 0)
    NumPut("UInt", mii.Size, mii, 0)
    NumPut("UInt", 0x100 | 0x20, mii, 4)                          ; MIIM_FTYPE | MIIM_DATA
    NumPut("UInt", 0x100 | (bilgi.sep ? 0x800 : 0), mii, 8)        ; MFT_OWNERDRAW (+ MFT_SEPARATOR)
    NumPut("UPtr", sayac, mii, p = 8 ? 48 : 32)                    ; dwItemData
    DllCall("SetMenuItemInfoW", "Ptr", d.m.Handle, "UInt", d.poz, "Int", 1, "Ptr", mii)
}

MenuFontu() {
    static hf := 0
    if !hf {
        ncm := Buffer(504, 0)
        NumPut("UInt", 504, ncm, 0)
        DllCall("SystemParametersInfoW", "UInt", 0x29, "UInt", 504, "Ptr", ncm, "UInt", 0)
        hf := DllCall("CreateFontIndirectW", "Ptr", ncm.Ptr + 224, "Ptr")   ; lfMenuFont
    }
    return hf
}

; WM_MEASUREITEM: satırın boyunu/enini bildir
MenuOlc(wParam, lParam, *) {
    if NumGet(lParam, 0, "UInt") != 1                 ; ODT_MENU değilse karışma
        return
    veri := NumGet(lParam, A_PtrSize = 8 ? 24 : 20, "UPtr")
    if !CizimMap.Has(veri)
        return
    c := CizimMap[veri]
    if c.sep {
        NumPut("UInt", 20, lParam, 12), NumPut("UInt", Max(9, AYAR.AyracKalin + 7), lParam, 16)
        return 1
    }
    hdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    eski := DllCall("SelectObject", "Ptr", hdc, "Ptr", MenuFontu(), "Ptr")
    boyut := Buffer(8, 0)
    DllCall("GetTextExtentPoint32W", "Ptr", hdc, "Str", c.yazi, "Int", StrLen(c.yazi), "Ptr", boyut)
    DllCall("SelectObject", "Ptr", hdc, "Ptr", eski)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdc)
    NumPut("UInt", NumGet(boyut, 0, "Int") + 44, lParam, 12)
    NumPut("UInt", NumGet(boyut, 4, "Int") + 4, lParam, 16)            ; diğer satırlarla aynı yükseklik
    return 1
}

; WM_DRAWITEM: satırı çiz
MenuCiz(wParam, lParam, *) {
    if NumGet(lParam, 0, "UInt") != 1
        return
    p := A_PtrSize
    veri := NumGet(lParam, p = 8 ? 56 : 44, "UPtr")
    if !CizimMap.Has(veri)
        return
    c := CizimMap[veri]
    durum := NumGet(lParam, 16, "UInt")
    hdc := NumGet(lParam, p = 8 ? 32 : 24, "Ptr")
    ro := p = 8 ? 40 : 28
    l := NumGet(lParam, ro, "Int"), t := NumGet(lParam, ro + 4, "Int")
    r := NumGet(lParam, ro + 8, "Int"), b := NumGet(lParam, ro + 12, "Int")
    rc := Buffer(16)

    if c.sep {
        Dikdortgen(hdc, rc, l, t, r, b, DllCall("GetSysColor", "Int", 4, "UInt"))      ; menü zemini
        k := AYAR.AyracKalin, ust := (t + b - k) // 2
        Dikdortgen(hdc, rc, l + 6, ust, r - 6, ust + k, 0x606060)                         ; ayraç çizgisi (Ayarlar'dan kalınlık)
        return 1
    }
    zemin := RenkBGR(c.renk)
    if durum & 1                                                     ; ODS_SELECTED: biraz koyulaştır
        zemin := Koyulastir(zemin, 0.80)
    Dikdortgen(hdc, rc, l, t, r, b, zemin)
    if durum & 1
        Cerceve(hdc, rc, l, t, r, b, Koyulastir(zemin, 0.6))
    DllCall("SetBkMode", "Ptr", hdc, "Int", 1)                       ; saydam
    DllCall("SetTextColor", "Ptr", hdc, "UInt", 0x000000)            ; yazı hep siyah
    eski := DllCall("SelectObject", "Ptr", hdc, "Ptr", MenuFontu(), "Ptr")
    NumPut("Int", l + 19, "Int", t, "Int", r - 8, "Int", b, rc)         ; yazı diğerleriyle aynı hizada
    DllCall("DrawTextW", "Ptr", hdc, "Str", c.yazi, "Int", -1, "Ptr", rc, "UInt", 0x20 | 0x4 | 0x800 | 0x8000)
    DllCall("SelectObject", "Ptr", hdc, "Ptr", eski)
    return 1
}

Dikdortgen(hdc, rc, l, t, r, b, bgr) {
    NumPut("Int", l, "Int", t, "Int", r, "Int", b, rc)
    fr := DllCall("CreateSolidBrush", "UInt", bgr, "Ptr")
    DllCall("FillRect", "Ptr", hdc, "Ptr", rc, "Ptr", fr)
    DllCall("DeleteObject", "Ptr", fr)
}

Cerceve(hdc, rc, l, t, r, b, bgr) {
    NumPut("Int", l, "Int", t, "Int", r, "Int", b, rc)
    fr := DllCall("CreateSolidBrush", "UInt", bgr, "Ptr")
    DllCall("FrameRect", "Ptr", hdc, "Ptr", rc, "Ptr", fr)
    DllCall("DeleteObject", "Ptr", fr)
}

Koyulastir(bgr, oran) {
    bb := Round(((bgr >> 16) & 0xFF) * oran), gg := Round(((bgr >> 8) & 0xFF) * oran), rr := Round((bgr & 0xFF) * oran)
    return (bb << 16) | (gg << 8) | rr
}

; menüde bir öğenin üstüne gelince tam metni ipucu olarak gösterir
MenuSecimIpucu(wParam, lParam, *) {
    if !AYAR.Ipucu
        return
    id := wParam & 0xFFFF, bayrak := (wParam >> 16) & 0xFFFF
    if (bayrak = 0xFFFF && !lParam) || (bayrak & 0x10) || (bayrak & 0x800) {
        ToolTip(, , , 20)
        return
    }
    anahtar := lParam "|" id
    if !IpucuMap.Has(anahtar) {
        ToolTip(, , , 20)
        return
    }
    CoordMode("ToolTip", "Screen"), CoordMode("Mouse", "Screen")
    MouseGetPos(&mx, &my)
    x := mx + 30
    try {
        WinGetPos(&wx, , &ww, , "ahk_class #32768")
        EkranAlani(wx, my, &el, &eu, &er, &ea)          ; menünün açıldığı ekran (1., 2. veya 3.)
        x := (wx + ww + 470 < er) ? wx + ww + 6 : Max(el, wx - 466)
    }
    ToolTip(Sar(IpucuMap[anahtar], 70), x, my, 20)
}

; ============================================================
;  UYKU MODU  ->  uyku\kapatma.py --arkaplan  (pencere açmaz)
;  Python, uyuma_ayar.json'daki alanı okur ("My chats (N)"),
;  N >= 1 ise alarm çalar. Sonuçları durum.json / son.png'ye yazar.
;  Bütün ayarlar Mesaj Yöneticisi › Ayarlar sekmesinden yapılır.
; ============================================================
UykuBetigi() => UYKU_KLASORU "\kapatma.py"

UykuPidOku() {
    f := UYKU_KLASORU "\calisiyor.pid"
    if !FileExist(f)
        return 0
    try t := Trim(FileRead(f))
    catch
        return 0
    return IsNumber(t) ? Integer(t) : 0
}

UykuCalisiyor() {
    pid := UykuPidOku()
    return pid && ProcessExist(pid)
}

; Python'u bulup çalıştırır (pythonw > pyw > python), pencere göstermez
PythonCalistir(argumanlar) {
    if !FileExist(UykuBetigi()) {
        MsgBox("Uyku modu dosyası bulunamadı:`n" UykuBetigi(), "Uyku modu", "Icon!")
        Log("HATA", "kapatma.py bulunamadı")
        return false
    }
    ; paketlerin kurulu olduğu Python kayıtlı değilse bir kere ara (birden fazla Python olabilir)
    kayitli := IniRead(AYAR_DOSYASI, "Ayar", "PythonYolu", "")
    if kayitli = "" || !FileExist(kayitli)           ; başka bilgisayardan gelen ayarda yol olmayabilir
        try UykuPythonBul()
    for exe in UykuPythonAdaylari() {
        try {
            Run('"' exe '" "' UykuBetigi() '" ' argumanlar, UYKU_KLASORU, "Hide")
            return true
        }
    }
    Log("HATA", "Python bulunamadı (" argumanlar ")")
    MsgBox("Python bulunamadı, Uyku modu çalışamıyor.`nPython kurulu ve PATH'e ekli olmalı.", "Uyku modu", "Icon!")
    return false
}

UykuBaslat(*) {
    global UykuBaslamaZamani
    if UykuCalisiyor()
        return true
    try FileDelete(UYKU_KLASORU "\dur.txt")
    try FileDelete(UYKU_KLASORU "\susturuldu.txt")
    try FileDelete(UYKU_KLASORU "\pay_durum.json")    ; önceki oturumun sonucu yeni sanılmasın
    if !PythonCalistir("--arkaplan")
        return false
    UykuBaslamaZamani := A_TickCount
    global UykuKalan := UykuAyarOku().aralik  ; sayım tam süreden (ör. 10) başlar
    global UykuIlkTik := true
    Log("BILGI", "Uyku modu başlatıldı")
    SetTimer(UykuBaslamaKontrol, -12000)      ; 12 sn sonra hâlâ çalışmıyorsa neden çalışmadığını göster
    return true
}

UykuDurdur() {
    pid := UykuPidOku()
    if pid && ProcessExist(pid) {
        try FileAppend("", UYKU_KLASORU "\dur.txt")
        loop 30 {                                     ; Python kendi kapansın (en çok 3 sn)
            if !ProcessExist(pid)
                break
            Sleep(100)
        }
        if ProcessExist(pid)
            ProcessClose(pid)
    }
    try FileDelete(UYKU_KLASORU "\calisiyor.pid")
    try FileDelete(UYKU_KLASORU "\dur.txt")
    DetectHiddenWindows(true)
    loop 5 {                                         ; açık kalmış alarm penceresi
        h := WinExist("YENİ SOHBET! ahk_class TkTopLevel")
        if !h
            break
        WinClose(h)
        Sleep(100)
    }
    Log("BILGI", "Uyku modu durduruldu")
}

UykuOkuBaslat() => PythonCalistir("--oku")

; 📱 telefona test bildirimi (ntfy) -> sonuç bildirim_sonuc.txt
BildirimTesti() {
    f := UYKU_KLASORU "\bildirim_sonuc.txt"
    try FileDelete(f)
    if !PythonCalistir("--bildirim-test")
        return
    AyarK["U_NtfyDurum"].Opt("c1565C0")
    AyarK["U_NtfyDurum"].Value := "Gönderiliyor…"
    BildirimSonucBekle(true)
}

BildirimSonucBekle(basla := false) {
    static bitis := 0
    f := UYKU_KLASORU "\bildirim_sonuc.txt"
    if basla {
        bitis := A_TickCount + 25000
        SetTimer(BildirimSonucBekle, 300)
        return
    }
    if FileExist(f) {
        SetTimer(BildirimSonucBekle, 0)
        try sonuc := Trim(FileRead(f, "UTF-8"))
        catch
            sonuc := "hata: okunamadı"
        tamam := sonuc = "ok"
        AyarK["U_NtfyDurum"].Opt(tamam ? "c2E7D32" : "cC62828")
        AyarK["U_NtfyDurum"].Value := tamam ? "✔ Gönderildi — telefonuna geldi mi?" : "✖ " SubStr(sonuc, 1, 60)
        Log(tamam ? "BILGI" : "HATA", "Telefon test bildirimi: " sonuc)
    } else if A_TickCount > bitis {
        SetTimer(BildirimSonucBekle, 0)
        AyarK["U_NtfyDurum"].Opt("cC62828")
        AyarK["U_NtfyDurum"].Value := "✖ Cevap gelmedi (internet / Python?)"
    }
}

; ---------- zamanlama: her saniye çalışır ----------
; süre bitince OCR okut -> sayım başa sarar -> bitince tekrar okut ...
UykuTik() {
    global UykuKalan, UykuIlkTik
    AlarmSesiKontrol()
    if FileExist(UYKU_KLASORU "\susturuldu.txt") {     ; alarmda DURDUR'a basıldı -> uyku modunu kapat
        try FileDelete(UYKU_KLASORU "\susturuldu.txt")
        if AYAR.Uyku {
            UykuDurdur()
            AYAR.Uyku := false
            AyarYaz("UykuModu", 0)
            UykuKalan := 0
            Log("BILGI", "Alarm susturuldu -> uyku modu kapatıldı")
            TrayTip("Alarm susturuldu, uyku modu kapatıldı", "Kısayol")
        }
    }
    if !AYAR.Uyku || !UykuCalisiyor() {
        if A_TickCount - UykuBaslamaZamani > 10000
            UykuKalan := 0
        try UykuDurumYaz()
        return
    }
    if UykuIlkTik                        ; başlatınca ilk saniye tam süreyi göster (10, 9, 8 ...)
        UykuIlkTik := false
    else if UykuKalan <= 1 {
        UykuTetikle()
        UykuKalan := UykuAyarOku().aralik
    } else
        UykuKalan--
    try UykuDurumYaz()
}

; alarm penceresi açıkken bilgisayarın sesini seçilen seviyeye getirir (0 = dokunma), kapanınca eski hâline döndürür
AlarmSesiKontrol() {
    static eskiSes := "", eskiSessiz := ""
    DetectHiddenWindows(true)
    alarm := WinExist("YENİ SOHBET! ahk_class TkTopLevel")
    if alarm && eskiSes = "" {
        seviye := UykuAyarOku().ses_seviye
        if !seviye
            return
        try {
            eskiSes := SoundGetVolume(), eskiSessiz := SoundGetMute()
            SoundSetMute(false)
            if eskiSes < seviye              ; sadece kısıksa açar, zaten yüksekse dokunmaz
                SoundSetVolume(seviye)
            Log("BILGI", "Alarm: ses %" seviye " yapıldı (önceki %" Round(eskiSes) ")")
        }
    } else if !alarm && eskiSes != "" {
        try {
            SoundSetVolume(eskiSes)
            SoundSetMute(eskiSessiz)
        }
        eskiSes := "", eskiSessiz := ""
    }
}

; Python'a "şimdi oku" de: önce okunacak alanları (LiveChat ve PayPanel) kapatan kendi
; pencerelerimizi bir anlığına ekran görüntüsünden çıkar (yoksa Mesaj Yöneticisi'nin resmini okur)
UykuTetikle() {
    static sonHata := ""
    a := UykuAyarOku()
    bolgeler := []                                    ; ekran görüntüsü alınacak alanlar
    if UykuPayHazir(a)                                ; PayPanel: her turda ekrandan (OCR) okunur
        bolgeler.Push([a.px1, a.py1, a.px2, a.py2])
    istek := ""                                       ; oku.txt: "" = LiveChat alanını da OCR ile oku
    if !a.lc_aktif                                    ; sadece PayPanel: LiveChat'e hiç bakılmaz
        istek := "paypanel"
    else if AYAR.UykuYontem = "sayfa" {
        ; ekranı okumadan: LiveChat sayfasındaki "My chats (N)" yazısını al, sayıyı Python'a (alarm) ilet
        n := MyChatsOku(&neden)
        if n >= 0 {
            if sonHata != "" {
                Log("BILGI", "Uyku modu: sayfadan okuma yine çalışıyor (My chats (" n "))")
                sonHata := ""
            }
            istek := "sayi:" n
        } else {
            if neden != sonHata {
                Log("UYARI", "Uyku modu: sayfadan okunamadı (" neden ")" (UykuOcrHazir() ? " — ekran okuma (OCR) ile denendi" : ""))
                sonHata := neden
            }
            if !UykuOcrHazir()                        ; OCR alanı da yoksa durumu bildir
                istek := "yok:" neden
            ; yoksa yedek: eski yöntem (ekran okuma) ile dene
        }
    }
    if istek = ""
        bolgeler.Push([a.x1, a.y1, a.x2, a.y2])
    gizlenen := []
    if bolgeler.Length {
        DetectHiddenWindows(false)
        for h in WinGetList("ahk_class AutoHotkeyGUI ahk_pid " DllCall("GetCurrentProcessId")) {
            try {
                WinGetPos(&wx, &wy, &ww, &wh, h)
                for b in bolgeler
                    if wx < b[3] && wx + ww > b[1] && wy < b[4] && wy + wh > b[2] {
                        ; pencere ekranda görünmeye devam eder, sadece ekran görüntüsüne girmez
                        ; (WDA_EXCLUDEFROMCAPTURE, Windows 10 2004+). Olmazsa eski yol: bir an saydam yap.
                        if !DllCall("SetWindowDisplayAffinity", "Ptr", h, "UInt", 0x11)
                            WinSetTransparent(0, h)
                        gizlenen.Push(h)
                        break
                    }
            }
        }
    }
    try FileDelete(UYKU_KLASORU "\cekildi.txt")
    try FileDelete(UYKU_KLASORU "\oku.txt")
    try FileAppend(istek, UYKU_KLASORU "\oku.txt", "UTF-8-RAW")
    ; Python görüntüleri alınca cekildi.txt yazar -> pencereler hemen geri gelir (en geç 2,5 sn)
    basla := A_TickCount
    if gizlenen.Length
        SetTimer(Bekle, 40)
    return

    Bekle() {
        if FileExist(UYKU_KLASORU "\cekildi.txt") || A_TickCount - basla > 2500 {
            SetTimer(Bekle, 0)
            GeriGoster(gizlenen)
        }
    }
}

; LiveChat kullanmayanlar için: sadece PayPanel mi izleniyor
UykuSadecePay() => !UykuAyarOku().lc_aktif

; ekran okuma (OCR) parçaları zorunlu mu: LiveChat ekrandan okunuyorsa ya da sadece PayPanel izleniyorsa
UykuOcrGerek() => AYAR.UykuYontem = "ocr" || UykuSadecePay()

; PayPanel izleniyor mu (seçili ve alanı belirlenmiş)
UykuPayHazir(a := "") {
    if !IsObject(a)
        a := UykuAyarOku()
    return a.pay_aktif && a.px2 > a.px1 + 5 && a.py2 > a.py1 + 5
}

GeriGoster(liste) {
    for h in liste {
        try DllCall("SetWindowDisplayAffinity", "Ptr", h, "UInt", 0)   ; ekran görüntülerine yine girsin
        try WinSetTransparent("Off", h)
    }
    try FileDelete(UYKU_KLASORU "\cekildi.txt")
}

; Ayarlar'daki "Şimdi oku": izleme açıksa hemen okut, kapalıysa tek seferlik Python başlat
; OCR için okuma alanı ayarlı mı (sayfadan okunamazsa yedek olarak kullanılır)
UykuOcrHazir() {
    a := UykuAyarOku()
    return a.x2 > a.x1 + 5 && a.y2 > a.y1 + 5
}

UykuSimdiOku() {
    global UykuKalan
    if AYAR.UykuYontem = "sayfa" && !UykuSadecePay() && !UykuCalisiyor() {
        SohbetTesti()                                 ; izleme kapalıyken: sadece sayfadan oku, sonucu göster
        return false
    }
    if UykuCalisiyor() {
        UykuTetikle()
        UykuKalan := UykuAyarOku().aralik
        return true
    }
    try FileDelete(UYKU_KLASORU "\hazir.txt")
    if !UykuOkuBaslat()
        return false
    UykuHazirBekle(true)
    return true
}

; tek seferlik Python hazır olunca (hazir.txt) okuma iste
UykuHazirBekle(basla := false) {
    static bitis := 0
    if basla {
        bitis := A_TickCount + 20000
        SetTimer(UykuHazirBekle, 200)
        return
    }
    if FileExist(UYKU_KLASORU "\hazir.txt") {
        try FileDelete(UYKU_KLASORU "\hazir.txt")
        SetTimer(UykuHazirBekle, 0)
        UykuTetikle()
    } else if A_TickCount > bitis
        SetTimer(UykuHazirBekle, 0)
}

; ---------- uyuma_ayar.json (Python ile ortak) ----------
UykuAyarOku() {
    a := {x1: 0, y1: 0, x2: 400, y2: 100, aralik: 10, konumlar: Map(), secili: "", ntfy: "", ntfy_aktif: true, alarm_sesi: "bip", ses_seviye: 0
        , pay_aktif: false, lc_aktif: true, px1: 0, py1: 0, px2: 0, py2: 0}
    f := UYKU_KLASORU "\uyuma_ayar.json"
    if !FileExist(f)
        return a
    s := DosyaOku(f)
    for k in ["x1", "y1", "x2", "y2", "aralik", "px1", "py1", "px2", "py2"]
        if RegExMatch(s, '"' k '"\s*:\s*(-?\d+)', &m)
            a.%k% := Integer(m[1])
    if RegExMatch(s, '"secili"\s*:\s*"((?:[^"\\]|\\.)*)"', &m)
        a.secili := JsonCoz(m[1])
    if RegExMatch(s, '"ntfy"\s*:\s*"((?:[^"\\]|\\.)*)"', &m)
        a.ntfy := JsonCoz(m[1])
    if RegExMatch(s, '"ntfy_aktif"\s*:\s*(true|false|1|0)', &m)
        a.ntfy_aktif := (m[1] = "true" || m[1] = "1")
    if RegExMatch(s, '"pay_aktif"\s*:\s*(true|false|1|0)', &m)
        a.pay_aktif := (m[1] = "true" || m[1] = "1")
    if RegExMatch(s, '"lc_aktif"\s*:\s*(true|false|1|0)', &m)
        a.lc_aktif := (m[1] = "true" || m[1] = "1")
    if !a.pay_aktif                              ; ikisi birden kapalı olamaz: PayPanel izlenmiyorsa LiveChat izlenir
        a.lc_aktif := true
    if RegExMatch(s, '"alarm_sesi"\s*:\s*"([^"]*)"', &m)
        a.alarm_sesi := m[1]
    if RegExMatch(s, '"ses_seviye"\s*:\s*(\d+)', &m)
        a.ses_seviye := Integer(m[1])
    else
        a.alarm_sesi := "bip"                    ; eski ayar (sert siren + %100) -> ilk zile geç
    if RegExMatch(s, 's)"konumlar"\s*:\s*\{(.*?)\}', &m) {
        blok := m[1], pos := 1
        while pos := RegExMatch(blok, '"((?:[^"\\]|\\.)*)"\s*:\s*\[\s*(-?\d+)\s*,\s*(-?\d+)\s*,\s*(-?\d+)\s*,\s*(-?\d+)\s*\]', &e, pos) {
            a.konumlar[JsonCoz(e[1])] := [Integer(e[2]), Integer(e[3]), Integer(e[4]), Integer(e[5])]
            pos += e.Len
        }
    }
    return a
}

UykuAyarYaz(a) {
    s := '{`n  "x1": ' a.x1 ',`n  "y1": ' a.y1 ',`n  "x2": ' a.x2 ',`n  "y2": ' a.y2 ',`n  "aralik": ' a.aralik ',`n  "konumlar": {'
    i := 0
    for ad, k in a.konumlar
        s .= (i++ ? "," : "") '`n    "' JsonKod(ad) '": [' k[1] ', ' k[2] ', ' k[3] ', ' k[4] ']'
    s .= (i ? "`n  " : "") '},`n  "secili": "' JsonKod(a.secili) '",`n  "ntfy": "' JsonKod(a.ntfy) '",`n  "ntfy_aktif": ' (a.ntfy_aktif ? "true" : "false") ',`n  "alarm_sesi": "' a.alarm_sesi '",`n  "ses_seviye": ' a.ses_seviye
      . ',`n  "pay_aktif": ' (a.pay_aktif ? "true" : "false") ',`n  "lc_aktif": ' (a.lc_aktif ? "true" : "false") ',`n  "px1": ' a.px1 ',`n  "py1": ' a.py1 ',`n  "px2": ' a.px2 ',`n  "py2": ' a.py2 '`n}`n'
    try {
        f := FileOpen(UYKU_KLASORU "\uyuma_ayar.json", "w", "UTF-8-RAW")   ; BOM'suz (Python için)
        f.Write(s)
        f.Close()
    } catch as e
        Log("HATA", "uyuma_ayar.json yazılamadı: " e.Message)
}

; durum.json: Python'un son okuması
UykuDurumOku() {
    f := UYKU_KLASORU "\durum.json"
    if !FileExist(f)
        return ""
    try s := DosyaOku(f)
    catch
        return ""
    d := {durum: "", mesaj: "", zaman: "", metin: "", sayi: 0, damga: FileGetTime(f, "M") FileGetSize(f)}
    for k in ["durum", "mesaj", "zaman", "metin"]
        if RegExMatch(s, '"' k '"\s*:\s*"((?:[^"\\]|\\.)*)"', &m)
            d.%k% := JsonCoz(m[1])
    if RegExMatch(s, '"sayi"\s*:\s*(\d+)', &m)
        d.sayi := Integer(m[1])
    return d
}

; pay_durum.json: Python'un PayPanel alanındaki son okuması
UykuPayDurumOku() {
    f := UYKU_KLASORU "\pay_durum.json"
    if !FileExist(f)
        return ""
    try s := DosyaOku(f)
    catch
        return ""
    d := {durum: "", mesaj: "", zaman: "", metin: "", talep: false, damga: FileGetTime(f, "M") FileGetSize(f)}
    for k in ["durum", "mesaj", "zaman", "metin"]
        if RegExMatch(s, '"' k '"\s*:\s*"((?:[^"\\]|\\.)*)"', &m)
            d.%k% := JsonCoz(m[1])
    d.talep := RegExMatch(s, '"var"\s*:\s*true') > 0
    return d
}

JsonKod(s) => StrReplace(StrReplace(s, "\", "\\"), '"', '\"')

JsonCoz(s) {
    s := StrReplace(s, '\"', '"')
    s := StrReplace(s, "\n", "`n")
    while RegExMatch(s, "\\u([0-9a-fA-F]{4})", &m)
        s := StrReplace(s, m[0], Chr(Integer("0x" m[1])))
    return StrReplace(s, "\\", "\")
}

; ekranı karartır, fareyle sürükleyerek dikdörtgen seçtirir -> [x1, y1, x2, y2]
EkrandanAlanSec(ipucu := "Okunacak alanı fareyle sürükleyerek seç   •   İptal: ESC") {
    CoordMode("Mouse", "Screen"), CoordMode("ToolTip", "Screen")
    vx := SysGet(76), vy := SysGet(77), vw := SysGet(78), vh := SysGet(79)
    ov := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale")
    ov.BackColor := "000000"
    ov.Show("x" vx " y" vy " w" vw " h" vh)
    WinSetTransparent(90, ov)
    kutu := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20")
    kutu.BackColor := "FF3030"
    MouseGetPos(&fx, &fy)
    EkranAlani(fx, fy, &el, &eu, &er, &ea)              ; yazı farenin olduğu ekranda çıksın
    ToolTip(ipucu, (el + er) // 2 - 200, eu + 30, 19)
    sonuc := "", iptal := false
    loop {
        if GetKeyState("Escape", "P") {
            iptal := true
            break
        }
        if GetKeyState("LButton", "P")
            break
        Sleep(10)
    }
    if !iptal {
        MouseGetPos(&x1, &y1)
        x2 := x1, y2 := y1
        while GetKeyState("LButton", "P") {
            MouseGetPos(&x2, &y2)
            l := Min(x1, x2), t := Min(y1, y2), w := Abs(x2 - x1), h := Abs(y2 - y1)
            if w > 2 && h > 2 {
                kutu.Show("NA x" l " y" t " w" w " h" h)
                WinSetTransparent(110, kutu)
            }
            if GetKeyState("Escape", "P") {
                iptal := true
                break
            }
            Sleep(15)
        }
        if !iptal && Abs(x2 - x1) >= 5 && Abs(y2 - y1) >= 5
            sonuc := [Min(x1, x2), Min(y1, y2), Max(x1, x2), Max(y1, y2)]
    }
    ToolTip(, , , 19)
    kutu.Destroy(), ov.Destroy()
    return sonuc
}



Sar(metin, genislik) {
    sonuc := "", satirSay := 0
    for satir in StrSplit(metin, "`n") {
        cizgi := ""
        for kelime in StrSplit(satir, " ") {
            if StrLen(cizgi) + StrLen(kelime) + 1 > genislik && cizgi != "" {
                sonuc .= cizgi "`n", cizgi := "", satirSay++
            }
            cizgi .= (cizgi = "" ? "" : " ") kelime
        }
        sonuc .= cizgi "`n", satirSay++
        if satirSay > 30
            return sonuc "…"
    }
    return RTrim(sonuc, "`n")
}

; mesajın rengi (yoksa "")
Renk(o) => o.HasOwnProp("renk") ? o.renk : ""

; "RRGGBB" -> 16x16 renkli kare (kenarı gri), menü simgesi olarak kullanılır
RenkKutusu(hex) {
    static onbellek := Map()
    if onbellek.Has(hex)
        return onbellek[hex]
    k := Integer("0x" hex) | 0xFF000000
    piks := Buffer(16 * 16 * 4)
    loop 16 {
        y := A_Index - 1
        loop 16 {
            x := A_Index - 1
            kenar := (x = 0 || y = 0 || x = 15 || y = 15)
            NumPut("UInt", kenar ? 0xFF707070 : k, piks, (y * 16 + x) * 4)
        }
    }
    hbm := DllCall("CreateBitmap", "Int", 16, "Int", 16, "UInt", 1, "UInt", 32, "Ptr", piks, "Ptr")
    onbellek[hex] := hbm
    return hbm
}

; "RRGGBB" -> Windows'un BGR renk değeri
RenkBGR(hex) => Integer("0x" SubStr(hex, 5, 2) SubStr(hex, 3, 2) SubStr(hex, 1, 2))

; QuickTextPaste'ten gelirken klasör bilgisi kaybolan ayraçları onarır:
; iki yanındaki mesajlar aynı klasördeyse ayraç da o klasöre aittir
AyraclariOnar() {
    say := 0
    for g in Gruplar {
        for k, o in g.ogeler {
            if !o.sep || Trim(o.etiket) != ""
                continue
            once := "", sonra := ""
            j := k - 1
            while j >= 1 && !IsObject(once) {
                if !g.ogeler[j].sep
                    once := g.ogeler[j]
                j--
            }
            j := k + 1
            while j <= g.ogeler.Length && !IsObject(sonra) {
                if !g.ogeler[j].sep
                    sonra := g.ogeler[j]
                j++
            }
            if !IsObject(once) || !IsObject(sonra)
                continue
            p1 := MesajKlasoru(once), p2 := MesajKlasoru(sonra)
            if p1 != "" && p1 == p2 {
                o.etiket := p1
                say++
            }
        }
    }
    return say
}

MesajKlasoru(o) {
    p := InStr(o.etiket, "/", , -1)
    return p ? Trim(SubStr(o.etiket, 1, p - 1), "/ ") : ""
}

; program kapanırken kaydedilmemiş değişiklik varsa sor
CikisKontrol(neden, kod) {
    ; program kapanırken (Windows kapanırken de) uyku modu kapatılır, bir dahaki açılışta açık gelmez
    if AYAR.Uyku || UykuCalisiyor() {
        AyarYaz("UykuModu", 0)
        try UykuDurdur()
    }
    if !Kirli
        return 0
    if MsgBox("Mesaj Yöneticisi'nde kaydedilmemiş değişiklikler var.`nKapatmadan önce kaydedilsin mi?", "Kısayol", "YesNo Icon?") = "Yes"
        DosyaKaydet()
    return 0
}

TuslariBekle() {
    for k in ["LWin", "RWin", "Ctrl", "Alt", "Shift"]
        KeyWait(k, "T1")
}

; ============================================================
;  YAPIŞTIRMA MOTORU
; ============================================================
YapistirSecim(metin, hedef, grupAd := "", etiket := "", *) {
    ToolTip(, , , 20)
    YapistirMetin(metin, hedef)
}

YapistirMetin(metin, hedef) {
    global PanoYedek, PanoBekliyor, SonPanoMetni, SonHedef := hedef
    if !AYAR.UyeAdi && IsimKoduVar(metin)
        metin := IsimKoduKaldir(metin)        ; Ayarlar'da kapalı: ad hiç yazılmaz
    adimlar := KodlariIsle(metin)          ; %...% kodlarını çözer (pencere açabilir)
    if !IsObject(adimlar)
        return false                       ; kullanıcı vazgeçti
    if WinExist("A") != hedef {            ; zaten öndeyse bekleme yapma
        try WinActivate(hedef)
        try WinWaitActive(hedef, , 0.5)
    }
    ; eski panoyu sakla (önceki yapıştırmanın geri yüklemesi bekliyorsa onu koru)
    SetTimer(PanoGeriYukle, 0)
    eskiyiGeriKoy := AYAR.PanoGeri && !AYAR.SonPano       ; "son mesaj panoda kalsın" açıksa eski pano geri gelmez
    if eskiyiGeriKoy && !PanoBekliyor
        PanoYedek := ClipboardAll()
    tamMetin := ""                                         ; gönderilen mesajın tamamı (panoda kalması için)
    for a in adimlar
        if a.t = "metin"
            tamMetin .= a.v
        else if a.t = "tus" && a.v = "{Enter}"
            tamMetin .= "`n"
    try {
        for i, a in adimlar {
            switch a.t {
                case "metin": MetinGonder(a.v, i < adimlar.Length)
                case "tus":   Send(a.v)
                case "bekle": Sleep(a.v)
            }
        }
    } catch as e
        Log("HATA", "Yapıştırma sırasında: " e.Message)
    ; eski panoyu beklemeden, arka planda geri koy -> yapıştırma anında biter
    if AYAR.SonPano {
        ; son gönderilen mesajın tamamı panoda kalır (hedef program yapıştırmayı bitirince konur)
        SonPanoMetni := RTrim(tamMetin, "`n")
        PanoBekliyor := false, PanoYedek := ""
        SetTimer(SonMesajiPanoyaKoy, -Max(400, AYAR.Bekleme * 2))
    } else if eskiyiGeriKoy {
        PanoBekliyor := true
        SetTimer(PanoGeriYukle, -Max(400, AYAR.Bekleme * 2))
    }
    return true
}

SonMesajiPanoyaKoy() {
    global SonPanoMetni
    if SonPanoMetni != ""
        A_Clipboard := SonPanoMetni
}

PanoGeriYukle() {
    global PanoYedek, PanoBekliyor
    PanoBekliyor := false
    if IsObject(PanoYedek)
        A_Clipboard := PanoYedek
    PanoYedek := ""
}

; sonraBekle: arkasından başka adım (Enter, Tab...) geliyorsa programın
; yapıştırmayı bitirmesi için kısa bekle; tek mesajda hiç beklemez
MetinGonder(s, sonraBekle := false) {
    if s = ""
        return
    if AYAR.Yontem = "yaz" {
        SendText(s)
        return
    }
    A_Clipboard := s
    if !ClipWait(0.5) {
        Log("UYARI", "Pano hazır olmadı, mesaj harf harf yazıldı")
        SendText(s)
        return
    }
    Send(AYAR.Yontem = "shiftins" ? "+{Insert}" : "^v")
    if sonraBekle
        Sleep(AYAR.Bekleme)
}

; ------------------------------------------------------------
;  %KOD% ÇÖZÜCÜ  (QuickTextPaste uyumlu)
;  Tuşlar : %send_enter% %send_tab% %send_shifttab% %TAB% %sleep_100% %nc%
;  Pano   : %pptxt%  (panodaki metin)
;  Üye    : %isim%   (LiveChat'te açık sohbetteki üyenin adı)
;  Tarih  : %DD% %D% %MM% %M% %MMM% %MMMM% %DDD% %DDDD% %YYYY% %YY%
;           %hh% %mm% %ss% %LDF% %LTF% %SDF% %CW% %CWL%  (+ _UC büyük harf)
;           %d+1% %d+-1% %addd+2% %wd:1% %mfd% %mld% %nmfd%
;           %C% takvimden tarih seç   %T% saat/metin sor   %no_time_fun%
; ------------------------------------------------------------
KodlariIsle(metin) {
    static bicim := Map("DD", "dd", "D", "d", "MM", "MM", "M", "M", "MMM", "MMM", "MMMM", "MMMM"
        , "DDD", "ddd", "DDDD", "dddd", "YYYY", "yyyy", "YY", "yy", "hh", "HH", "mm", "mm", "ss", "ss"
        , "LDF", "LongDate", "SDF", "ShortDate", "LTF", "HH:mm:ss")
    if !InStr(metin, "%")
        return [{t: "metin", v: metin}]

    adimlar := [], tampon := "", pos := 1, hitap := ""
    bugun := A_Now, tarih := A_Now, tarihKapali := false, pano := ""

    Bosalt() {
        if tampon != ""
            adimlar.Push({t: "metin", v: tampon})
        tampon := ""
    }

    while p := RegExMatch(metin, "%([A-Za-z_]+(?:[+:]-?\d+|_\d+)?)%", &m, pos) {
        tampon .= SubStr(metin, pos, p - pos)
        kod := m[1], bilinen := true
        if kod == "send_enter"
            Bosalt(), adimlar.Push({t: "tus", v: "{Enter}"})
        else if kod == "send_tab"
            Bosalt(), adimlar.Push({t: "tus", v: "{Tab}"})
        else if kod == "send_shifttab"
            Bosalt(), adimlar.Push({t: "tus", v: "+{Tab}"})
        else if RegExMatch(kod, "^sleep_(\d+)$", &s)
            Bosalt(), adimlar.Push({t: "bekle", v: Integer(s[1])})
        else if kod == "TAB"
            tampon .= "`t"
        else if kod == "nc"
            tampon .= ""
        else if kod = "isim"                       ; LiveChat'ten üyenin adı (uye.ahk)
            tampon .= UyeAdiKodu(SonHedef)
        else if kod = "hitap" {                    ; Bey / Hanım sorulur (B / H tuşu) — mesajda birden çok varsa bir kez
            if hitap = ""
                hitap := HitapSor(InStr(metin, "%isim%") ? SonUyeAdi : "")
            if hitap = ""
                return ""                          ; Esc: vazgeçildi, hiçbir şey yapıştırılmaz
            tampon .= hitap
        }
        else if kod == "pptxt"
            tampon .= (pano := (pano != "" ? pano : A_Clipboard))
        else if kod == "no_time_fun"
            tarihKapali := true
        else if kod == "T" {
            r := TemaliGiris("Eklenecek saati / metni yaz:", "Kısayol", FormatTime(, "HH:mm"), 300)
            if r.Result != "OK"
                return ""
            tampon .= r.Value
        } else if tarihKapali
            bilinen := false
        else if kod == "C" {
            secim := TarihSor()
            if secim = ""
                return ""
            bugun := tarih := secim SubStr(A_Now, 9)
        } else if RegExMatch(kod, "^d\+(-?\d+)$", &s)
            tarih := DateAdd(bugun, Integer(s[1]), "Days")
        else if RegExMatch(kod, "^addd\+(-?\d+)$", &s)
            tarih := DateAdd(tarih, Integer(s[1]), "Days")
        else if RegExMatch(kod, "^wd:([0-6])$", &s) {
            fark := Mod(Integer(s[1]) + 1 - Integer(FormatTime(tarih, "WDay")) + 7, 7)
            tarih := DateAdd(tarih, fark = 0 ? 7 : fark, "Days")
        } else if kod == "mfd"
            tarih := SubStr(tarih, 1, 6) "01" SubStr(tarih, 9)
        else if kod == "nmfd" || kod == "mld" {
            ilk := SubStr(tarih, 1, 6) "01" SubStr(tarih, 9)
            sonraki := SubStr(DateAdd(ilk, 32, "Days"), 1, 6) "01" SubStr(tarih, 9)
            tarih := (kod == "mld") ? DateAdd(sonraki, -1, "Days") : sonraki
        } else if kod == "CW" || kod == "CWL" {
            hafta := Integer(SubStr(FormatTime(tarih, "YWeek"), 5))
            tampon .= (kod == "CWL") ? Format("{:02}", hafta) : hafta
        } else if bicim.Has(kod)
            tampon .= FormatTime(tarih, bicim[kod])
        else if RegExMatch(kod, "^(.+)_UC$", &s) && bicim.Has(s[1])
            tampon .= TrBuyuk(FormatTime(tarih, bicim[s[1]]))
        else
            bilinen := false

        if bilinen
            pos := p + m.Len
        else {
            tampon .= "%"          ; tanınmayan: olduğu gibi bırak (ör. %50 indirim)
            pos := p + 1
        }
    }
    tampon .= SubStr(metin, pos)
    Bosalt()
    return adimlar
}

TrBuyuk(s) => StrUpper(StrReplace(StrReplace(s, "i", "İ"), "ı", "I"))

TarihSor() {
    sonuc := ""
    tg := Gui("+AlwaysOnTop +ToolWindow", "Tarih seç")
    tg.SetFont("s10", "Segoe UI")
    mc := tg.Add("MonthCal")
    b := tg.Add("Button", "Default w100", "Tamam")
    b.OnEvent("Click", Tamam)
    tg.OnEvent("Close", (*) => tg.Destroy())
    tg.OnEvent("Escape", (*) => tg.Destroy())
    hwnd := tg.Hwnd
    EkrandaGoster(tg)
    WinWaitClose("ahk_id " hwnd)
    return sonuc

    Tamam(*) {
        sonuc := SubStr(mc.Value, 1, 8)
        tg.Destroy()
    }
}

; ============================================================
;  QUICKTEXTPASTE'TEN İÇE AKTARMA
; ============================================================
; içe aktarma seçimi: "degistir" (mevcutları sil, bunları kur) | "ekle" | "" (vazgeç)
QtpIceAktarSor(n, ayrac, grupSay, adlar) {
    sonuc := ""
    sahip := (IsSet(G) && IsObject(G) && WinExist("ahk_id " G.Hwnd)) ? G : ""
    q := Gui((sahip ? "+Owner" sahip.Hwnd " " : "") "-MinimizeBox", "QuickTextPaste'ten içe aktar")
    q.SetFont("s10", "Segoe UI")
    q.SetFont("s13 bold")
    TemaBaslik(q.Add("Text", "x20 y16 w520", "📥  " (n + ayrac) " mesaj bulundu"))
    q.SetFont("s10 norm")
    TemaSoluk(q.Add("Text", "x20 y+4 w520 cGray", grupSay " kısayol  •  " n " metin + " ayrac " ayraç  (QuickTextPaste'teki gibi)"))
    q.Add("Text", "x20 y+10 w520", Trim(adlar))
    q.SetFont("s10 bold")
    b1 := q.Add("Button", "x20 y+18 w520 h36", "Mevcut mesajları SİL, bunları kur")
    q.SetFont("s10 norm")
    b2 := q.Add("Button", "x20 y+8 w520 h32", "Mevcut mesajları koru, bunları sonlarına ekle")
    b3 := q.Add("Button", "x20 y+8 w520 h30", "Vazgeç")
    TemaSoluk(q.Add("Text", "x20 y+10 w520 cGray", "Her iki durumda da önce otomatik yedek alınır, Düzen › Geri al ile geri dönebilirsin."))
    b1.OnEvent("Click", Sec.Bind("degistir"))
    b2.OnEvent("Click", Sec.Bind("ekle"))
    b3.OnEvent("Click", (*) => q.Destroy())
    q.OnEvent("Close", (*) => q.Destroy())
    q.OnEvent("Escape", (*) => q.Destroy())
    try TemaUygula(q)
    try PencereSimgesi(q)
    hwnd := q.Hwnd
    if sahip
        sahip.Opt("+Disabled")
    EkrandaGoster(q, "w560")
    b3.Focus()
    WinWaitClose("ahk_id " hwnd)
    if sahip {
        sahip.Opt("-Disabled")
        WinActivate("ahk_id " sahip.Hwnd)
    }
    return sonuc

    Sec(secim, *) {
        sonuc := secim
        q.Destroy()
    }
}

QtpKisayolAdi(s) {
    s := Trim(s)
    s := RegExReplace(s, "i)^L-Win\+", "Win+")
    s := RegExReplace(s, "i)^R-Win\+", "RWin+")
    s := RegExReplace(s, "i)^L-Mouse\+", "Fare-Sol+")
    s := RegExReplace(s, "i)^M-Mouse\+", "Fare-Orta+")
    s := RegExReplace(s, "i)^R-Mouse\+", "Fare-Sağ+")
    return s
}

QtpCoz(icerik) {
    icerik := StrReplace(icerik, "`r", "")
    QMetin := Map(), QSira := Map(), QEtiket := Map(), bolum := "list_text"
    for satir in StrSplit(icerik, "`n") {
        if RegExMatch(satir, "^\[(.+)\]", &m) {
            bolum := m[1]
            continue
        }
        if !RegExMatch(satir, "^text_(\d+)=(.*)$", &m)
            continue
        i := Integer(m[1])
        switch bolum {
            case "list_text":  QMetin[i] := m[2]
            case "list_order": QSira[i] := m[2]
            case "list_label": QEtiket[i] := m[2]
        }
    }
    sira := ""
    for i, v in QMetin {
        sv := QSira.Get(i, "0")
        sira .= Format("{:010}|{:08}", IsNumber(sv) ? Integer(sv) : 0, i) "`n"
    }
    gruplar := [], bul := Map()
    if sira = ""
        return gruplar
    for s in StrSplit(Sort(Trim(sira, "`n")), "`n") {
        i := Integer(StrSplit(s, "|")[2])
        if !RegExMatch(QMetin[i], "^(.+?)=(.*)$", &m)
            continue
        ad := QtpKisayolAdi(m[1]), hk := KisayolCevir(ad)
        if hk = "" {
            Log("UYARI", "İçe aktarılamayan kısayol: " m[1])
            continue
        }
        if !bul.Has(hk) {
            bul[hk] := {ad: ad, hk: hk, ogeler: []}
            gruplar.Push(bul[hk])
        }
        g := bul[hk]
        govde := RegExReplace(m[2], "<E<N<D\|?$")
        etiket := Trim(QEtiket.Get(i, ""))
        if InStr(govde, "MenuBreak:") = 1 || RegExMatch(etiket, "(^|/)MenuBreak:$") {
            g.ogeler.Push({sep: true, etiket: Trim(RegExReplace(etiket, "/?MenuBreak:$"), "/ "), metin: ""})
            continue
        }
        metin := Trim(StrReplace(govde, "\n", "`n"), " `t`n")
        if metin != ""
            g.ogeler.Push({sep: false, etiket: etiket, metin: metin})
    }
    ; içinde hiç mesaj olmayan kısayolları alma (QTP'de boş kalan Win+V, Win+1 gibi
    ; satırlar Windows'un kendi kısayollarını boşuna kapatmasın), kısayolları sırala
    liste := ""
    for g in gruplar {
        n := 0
        for o in g.ogeler
            n += !o.sep
        if n
            liste .= g.ad "`t" A_Index "`n"
    }
    sirali := []
    if liste != ""
        for satir in StrSplit(Sort(Trim(liste, "`n")), "`n")
            sirali.Push(gruplar[Integer(StrSplit(satir, "`t")[2])])
    return sirali
}

; ---------- QuickTextPaste için dışa aktar (.ini) ----------
; Bütün kısayollar QuickTextPaste'in kendi dosya biçiminde (QuickTextPaste.ini, UTF-16) kaydedilir.
;   [list_text]  text_000=L-Win+B=mesaj\nikinci satır<E<N<D|
;   [list_order] text_000=1        (sıra)
;   [list_label] text_000=klasör/etiket
; Notlar ve kısayol çubuğu düğmeleri (QTP'de karşılığı yok) alınmaz.
; %isim% -> xx, %hitap% -> Bey olur (QTP bu kodları bilmez).
QtpKisayolYazimi(ad) {
    ad := Trim(ad)
    ad := RegExReplace(ad, "i)^Win\+", "L-Win+")
    ad := RegExReplace(ad, "i)^RWin\+", "R-Win+")
    ad := RegExReplace(ad, "i)^Fare-Sol\+", "L-Mouse+")
    ad := RegExReplace(ad, "i)^Fare-Orta\+", "M-Mouse+")
    ad := RegExReplace(ad, "i)^Fare-Sağ\+", "R-Mouse+")
    return ad
}

QtpMetni(metin) {
    metin := StrReplace(metin, "%isim%", "xx")
    metin := StrReplace(metin, "%hitap%", "Bey")
    metin := StrReplace(metin, "`r", "")
    return StrReplace(metin, "`n", "\n")
}

QtpDisaAktar(*) {
    metinler := [], siralar := [], etiketler := [], kisayolSay := 0, atlanan := []
    for g in Gruplar {
        if NotMu(g) || SubStr(g.hk, 1, 6) = "cubuk_" {
            atlanan.Push(g.ad)
            continue
        }
        tus := QtpKisayolYazimi(g.ad), say := 0
        for o in g.ogeler {
            if o.sep {
                metinler.Push(tus "=MenuBreak:")
                etiketler.Push((o.etiket != "" ? o.etiket "/" : "") "MenuBreak:")
            } else {
                metinler.Push(tus "=" QtpMetni(o.metin))
                etiketler.Push(StrReplace(StrReplace(o.etiket, "`r", ""), "`n", " "))
                say++
            }
            siralar.Push(metinler.Length)
        }
        kisayolSay += say > 0
    }
    if !metinler.Length {
        Bildir("Aktarılacak mesaj yok", "QuickTextPaste'e aktarılacak kısayol bulunamadı.", "uyari", "Dışa aktar")
        return
    }
    f := FileSelect("S16", A_Desktop "\QuickTextPaste.ini", "QuickTextPaste için dışa aktar", "QuickTextPaste dosyası (*.ini)")
    if f = ""
        return
    if !RegExMatch(f, "i)\.ini$")
        f .= ".ini"
    simdi := DateDiff(A_NowUTC, "19700101000000", "Seconds")
    s := "[Program]`nTestIni=" simdi "`nm_show_tree=1`nlistcmd_count=" metinler.Length "`nlast_backup=" simdi "`n[list_text]`n"
    for i, t in metinler
        s .= Format("text_{:03}=", i - 1) t "<E<N<D|`n"
    s .= "[list_order]`n"
    for i, n in siralar
        s .= Format("text_{:03}=", i - 1) n "`n"
    s .= "[list_label]`n"
    for i, e in etiketler
        s .= Format("text_{:03}=", i - 1) e "`n"
    try {
        d := FileOpen(f, "w", "UTF-16")                  ; QuickTextPaste'in kendi dosyası gibi UTF-16
        d.Write(StrReplace(s, "`n", "`r`n"))
        d.Close()
    } catch as e {
        Bildir("Kaydedilemedi", e.Message, "hata", "Dışa aktar")
        return
    }
    Log("BILGI", "QuickTextPaste için dışa aktarıldı: " f " (" kisayolSay " kısayol, " metinler.Length " satır)")
    Bildir("QuickTextPaste dosyası hazır ✔"
        , kisayolSay " kısayol, " metinler.Length " mesaj/ayraç kaydedildi:`n" f "`n`n"
        . "QuickTextPaste'te kullanmak için: QuickTextPaste'i kapat, kendi klasöründeki QuickTextPaste.ini dosyasının yedeğini al ve bu dosyayı onun yerine koy, sonra QuickTextPaste'i aç.`n`n"
        . "%isim% → xx, %hitap% → Bey olarak yazıldı."
        . (atlanan.Length ? "`nNotlar ve kısayol çubuğu düğmeleri QuickTextPaste'te karşılığı olmadığı için alınmadı." : "")
        , "tamam", "Dışa aktar")
}

QtpIceAktar(kaynak) {
    global Gruplar
    if kaynak = "dosya" {
        f := FileSelect(1, A_ScriptDir, "QuickTextPaste .ini dosyasını seç", "INI dosyası (*.ini)")
        if f = ""
            return
        icerik := DosyaOku(f)
    } else
        icerik := A_Clipboard
    yeni := QtpCoz(icerik)
    n := 0, ayrac := 0, adlar := ""
    for g in yeni {
        k := 0
        for o in g.ogeler
            k += !o.sep, ayrac += o.sep
        n += k
        adlar .= g.ad " (" g.ogeler.Length ")   "
    }
    Log("BILGI", "QTP içe aktarma: " (kaynak = "dosya" ? f : "pano") " -> " yeni.Length " kısayol, " (n + ayrac) " mesaj (" ayrac " ayraç dahil)")
    if n = 0 {
        Bildir("Kayıt bulunamadı", "Seçilen dosyada QuickTextPaste mesajı bulunamadı.`nDosyanın QuickTextPaste.ini olduğundan emin ol.", "uyari", "İçe aktar")
        return
    }
    r := QtpIceAktarSor(n, ayrac, yeni.Length, adlar)
    if r = ""
        return
    r := r = "degistir" ? "No" : "Yes"
    if r = "Cancel"
        return
    GeriAlKaydet()
    if r = "No" {
        for g in Gruplar                 ; notlar içe aktarmada silinmez
            if NotMu(g)
                yeni.Push(g)
        Gruplar := yeni
    } else {
        for yg in yeni {
            mevcut := ""
            for g in Gruplar
                if g.hk = yg.hk
                    mevcut := g
            if IsObject(mevcut)
                for o in yg.ogeler
                    mevcut.ogeler.Push(o)
            else
                Gruplar.Push(yg)
        }
    }
    KisayollariKaydet()
    DosyaKaydet()
    GrupListesiDoldur(1)
    Log("BILGI", "QuickTextPaste'ten " (n + ayrac) " mesaj içe aktarıldı (" ayrac " ayraç dahil, " (r = "No" ? "değiştir" : "ekle") ")")
    TrayTip((n + ayrac) " mesaj içe aktarıldı.", "Kısayol")
}

; ============================================================
;  ÇOKLU MONİTÖR  (1., 2., 3. ekran)
; ============================================================
; (x, y) noktasının bulunduğu ekranın çalışma alanı (görev çubuğu hariç); hiçbirinde değilse en yakın / birincil
EkranAlani(x, y, &l, &u, &r, &a) {
    MonitorGetWorkArea(MonitorGetPrimary(), &l, &u, &r, &a)
    enIyi := ""
    loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index, &ml, &mu, &mr, &ma)
        if x >= ml && x < mr && y >= mu && y < ma {
            l := ml, u := mu, r := mr, a := ma
            return A_Index
        }
        ; en yakın ekran (nokta ekranların dışında kalırsa)
        dx := x < ml ? ml - x : (x >= mr ? x - mr + 1 : 0)
        dy := y < mu ? mu - y : (y >= ma ? y - ma + 1 : 0)
        if enIyi = "" || dx + dy < enIyi
            enIyi := dx + dy, l := ml, u := mu, r := mr, a := ma
    }
    return 0
}

; nokta herhangi bir ekranın üstünde mi?
EkrandaMi(x, y) {
    loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index, &l, &u, &r, &a)
        if x >= l && x < r && y >= u && y < a
            return true
    }
    return false
}

; pencereyi doğru ekranda gösterir:
;  - sahibi (ör. Kısayol Yöneticisi) varsa onun ortasında, o hangi ekrandaysa orada
;  - sahibi yoksa farenin olduğu ekranın ortasında
;  - pencere daha önce gösterildiyse kullanıcının bıraktığı yerde kalır
EkrandaGoster(g, secenek := "") {
    if g.HasOwnProp("_gosterildi") && DllCall("IsWindow", "Ptr", g.Hwnd) {
        g.Show(secenek)
        return
    }
    g._gosterildi := true
    g.Show(secenek " Hide")
    rc := Buffer(16, 0)
    DllCall("GetWindowRect", "Ptr", g.Hwnd, "Ptr", rc)
    w := NumGet(rc, 8, "Int") - NumGet(rc, 0, "Int"), h := NumGet(rc, 12, "Int") - NumGet(rc, 4, "Int")
    sahip := DllCall("GetWindow", "Ptr", g.Hwnd, "UInt", 4, "Ptr")          ; GW_OWNER
    if sahip && DllCall("IsWindowVisible", "Ptr", sahip) && !DllCall("IsIconic", "Ptr", sahip) {
        DllCall("GetWindowRect", "Ptr", sahip, "Ptr", rc)
        cx := (NumGet(rc, 0, "Int") + NumGet(rc, 8, "Int")) // 2
        cy := (NumGet(rc, 4, "Int") + NumGet(rc, 12, "Int")) // 2
        EkranAlani(cx, cy, &l, &u, &r, &a)
        x := cx - w // 2, y := cy - h // 2
    } else {
        CoordMode("Mouse", "Screen")
        MouseGetPos(&cx, &cy)
        EkranAlani(cx, cy, &l, &u, &r, &a)
        x := l + (r - l - w) // 2, y := u + (a - u - h) // 2
    }
    x := Max(l, Min(x, r - w)), y := Max(u, Min(y, a - h))      ; ekrandan taşmasın
    g.Show(secenek " x" x " y" y)
}
