; ============================================================
;  uzanti.ahk  -  «Sayacı başlat»: LiveChat sayacını tarayıcıya kalıcı kurma rehberi
;
;  Sayaç tarayıcı uzantısı (livechat-uzanti\) olarak bir kez kurulur, LiveChat her açıldığında
;  kendiliğinden başlar. Pencere, kullanılan tarayıcıya göre adımları gösterir.
;    uzantı yolu       : Brave, Chrome, Edge, Opera / Opera GX, Vivaldi
;    Tampermonkey yolu : Firefox (imzasız uzantıyı her kapanışta siler), Yandex (mağaza dışı
;                        uzantıyı kapatır) ve uzantının tutmadığı diğer tarayıcılar
;  «Kurmadan başlat» eski yöntemdir: kodu konsola yapıştırır (uye.ahk › SayacKonsolBaslat).
; ============================================================

; ad, exe, uzantılar sayfası ("" = Tampermonkey yolu), geliştirici modu düğmesinin yeri, not
UzantiTarayicilari() => [
    {ad: "Brave",              exe: "brave.exe",   adres: "brave://extensions",   yer: "Sağ üstte", not: ""},
    {ad: "Google Chrome",      exe: "chrome.exe",  adres: "chrome://extensions",  yer: "Sağ üstte", not: ""},
    {ad: "Microsoft Edge",     exe: "msedge.exe",  adres: "edge://extensions",    yer: "Soldaki menüde", not: ""},
    {ad: "Opera / Opera GX",   exe: "opera.exe",   adres: "opera://extensions",   yer: "Sağ üstte"
        , not: "Opera'yı kapatıp açınca uzantı listeden silinmişse yukarıdan «Başka tarayıcı (Tampermonkey)» seçip o adımları uygula."},
    {ad: "Vivaldi",            exe: "vivaldi.exe", adres: "vivaldi://extensions", yer: "Sağ üstte", not: ""},
    {ad: "Yandex",             exe: "browser.exe", adres: "", yer: "", not: "Yandex, mağaza dışından kurulan uzantıları kapattığı için sayaç burada Tampermonkey ile kurulur."},
    {ad: "Firefox",            exe: "firefox.exe", adres: "", yer: "", not: "Firefox, mağaza dışından kurulan uzantıyı her kapanışta sildiği için sayaç burada Tampermonkey ile kurulur."},
    {ad: "Başka tarayıcı (Tampermonkey)", exe: "", adres: "", yer: "", not: ""}
]

UzantiKlasoru() => A_ScriptDir "\livechat-uzanti"

; seçilen tarayıcının 5 adımı: [yazı, düğme yazısı, kopyalanacak metni veren işlev]
UzantiAdimlari(b) {
    son := ["LiveChat sekmesini yenile (F5). Sekme adında yandaki gibi ⏱ ve sürüm görünüyorsa sayaç hazır.", "", ""]
    if b.adres != ""
        return [
            ["Yeni bir sekme aç, adres çubuğuna şunu yapıştırıp Enter'a bas:  " b.adres, "Adresi kopyala", () => b.adres],
            [b.yer " «Geliştirici modu»nu aç  (Developer mode).", "", ""],
            ["«Paketlenmemiş öğe yükle» düğmesine bas  (Load unpacked).", "", ""],
            ["Açılan pencerede alttaki «Klasör» kutusuna klasör yolunu yapıştır, «Klasör Seç»e bas.", "Yolu kopyala", UzantiKlasoru],
            son
        ]
    return [
        ["Tarayıcına Tampermonkey eklentisini kur:  www.tampermonkey.net", "Adresi kopyala", () => "https://www.tampermonkey.net"],
        ["Tampermonkey simgesine tıkla, «Yeni betik oluştur»u seç  (Create a new script).", "", ""],
        ["Açılan sayfadaki her şeyi sil (Ctrl+A, Delete) ve sayaç kodunu yapıştır.", "Kodu kopyala", UzantiBetikKodu],
        ["Ctrl+S'ye bas. Sayaç çıkmazsa eklenti ayrıntılarında «Kullanıcı komut dosyalarına izin ver»i aç.", "", ""],
        son
    ]
}

; Tampermonkey'e yapıştırılacak kod: Ayarlar'daki süre ve ses de içine yazılır
UzantiBetikKodu() {
    kod := FileRead(A_ScriptDir "\livechat\livechat_sayac.user.js", "UTF-8")
    son := "// ==/UserScript=="
    return StrReplace(kod, son, son "`r`n" SayacAyarKodu(), , , 1)
}

; öndeki / LiveChat'in açık olduğu tarayıcının listedeki sırası (bulunamazsa 1)
UzantiTarayiciSira(pencere) {
    exe := ""
    try exe := pencere ? WinGetProcessName("ahk_id " pencere) : ""
    for i, b in UzantiTarayicilari()
        if b.exe != "" && b.exe = exe
            return i
    return 1
}

; ⏱ Sayacı başlat
LiveChatSayacBaslat(*) {
    static acik := 0
    if acik && WinExist("ahk_id " acik) {
        WinActivate("ahk_id " acik)
        return
    }
    if !FileExist(UzantiKlasoru() "\manifest.json") {
        Bildir("Uzantı klasörü bulunamadı", "Şu klasör yok ya da eksik:`n" UzantiKlasoru() "`n`nSayaç bu seferlik eski yöntemle başlatılacak.", "uyari", "LiveChat sayacı")
        SayacKonsolBaslat()
        return
    }
    pencere := UyeTarayiciBul(0), surum := ""
    try if RegExMatch(WinGetTitle("ahk_id " pencere), "⏱([\d.]+)", &m)
        surum := m[1]
    ; tarayıcıda adımları yaparken görünsün diye hep üstte; ana pencereyi kilitlemez
    ug := Gui("+AlwaysOnTop -MinimizeBox", "LiveChat sayacı")
    ug.SetFont("s14 bold", "Segoe UI")
    baslik := ug.Add("Text", "x24 y18 w532", "Sayacı tarayıcına bir kez kur")
    ug.SetFont("s10 norm")
    ug.Add("Text", "x24 y+4 w532", surum != ""
        ? "✔  Sayaç (" surum ") LiveChat sekmesinde şu an çalışıyor. Uzantıyı kurduysan bir şey yapmana gerek yok."
        : "Kurunca LiveChat her açıldığında sayaç kendiliğinden başlar, bu düğmeye bir daha basman gerekmez.")
    adlar := []
    for b in UzantiTarayicilari()
        adlar.Push(b.ad)
    ug.Add("Text", "x24 y+20 w84", "Tarayıcın:")
    sec := ug.Add("DropDownList", "x108 yp-4 w280", adlar)
    TemaCizgi(ug.Add("Text", "x24 y+14 w532 h1"))
    satirlar := []
    loop 5 {
        ug.SetFont("s12 bold")
        no := ug.Add("Text", "x24 y" (164 + (A_Index - 1) * 50) " w24", A_Index)
        TemaBaslik(no)
        ug.SetFont("s10 norm")
        yazi := ug.Add("Text", "x52 yp+1 w350 h40")
        dugme := ug.Add("Button", "x416 yp-3 w140 h30")
        dugme.OnEvent("Click", Kopyala.Bind(A_Index))
        satirlar.Push({yazi: yazi, dugme: dugme})
    }
    ornek := A_ScriptDir "\livechat\sekme_ornek.png"            ; 5. adım: sekmenin nasıl görüneceği
    if FileExist(ornek) {
        satirlar[5].yazi.Move(, , 320)
        ug.Add("Picture", "x381 y362 w175 h39", ornek)
    }
    aciklama := TemaSoluk(ug.Add("Text", "x24 y418 w532 h38"))
    TemaCizgi(ug.Add("Text", "x24 y462 w532 h1"))
    TemaSoluk(ug.Add("Text", "x24 y476 w250 h36", "Kurmak istemiyorsan sayacı bu seferlik başlatabilirsin."))
    eski := ug.Add("Button", "x284 y476 w150 h32", "Kurmadan başlat")
    ug.SetFont("s10 bold")
    kapat := ug.Add("Button", "x446 y476 w110 h32 Default", "Kapat")
    adimlar := []
    sec.OnEvent("Change", (*) => Goster())
    eski.OnEvent("Click", (*) => (ug.Destroy(), SayacKonsolBaslat()))
    for olay in ["Close", "Escape"]
        ug.OnEvent(olay, (*) => ug.Destroy())
    kapat.OnEvent("Click", (*) => ug.Destroy())
    sec.Choose(UzantiTarayiciSira(pencere))
    Goster()
    TemaUygula(ug)
    PencereSimgesi(ug)
    baslik.SetFont("c" AktifTema().vurgu)
    acik := ug.Hwnd
    EkrandaGoster(ug, "w580 h524")
    kapat.Focus()

    Goster() {
        b := UzantiTarayicilari()[sec.Value]
        adimlar := UzantiAdimlari(b)
        for i, a in adimlar {
            satirlar[i].yazi.Value := a[1]
            satirlar[i].dugme.Visible := a[2] != ""
            satirlar[i].dugme.Text := a[2]
        }
        aciklama.Value := b.not
    }
    Kopyala(i, *) {
        d := satirlar[i].dugme, a := adimlar[i]
        try A_Clipboard := a[3].Call()
        catch as e {
            Log("HATA", "Uzantı rehberi: kopyalanamadı: " e.Message)
            d.Text := "Kopyalanamadı"
            return
        }
        d.Text := "✔ Kopyalandı"
        SetTimer(GeriYaz, -1500)
        GeriYaz() {
            try if d.Text = "✔ Kopyalandı"       ; bu arada başka tarayıcı seçildiyse / pencere kapandıysa dokunma
                d.Text := a[2]
        }
    }
}
