; ============================================================
;  cubuk.ahk  -  Ekranda hep açık duran kısayol çubuğu
;  [⋮]  A · Genel  B · Bonus  C · Çekim  G · Güvenlik  H · Hesap  T · Çerez  X · Oyun  Y · Yatırım  [⚙]
;  Her harfin kendi mesajları var ([Çubuk+A] ...), Win+ kısayollarından ayrı.
;  Harfe tıkla -> mesaj menüsü açılır, seçilen mesaj çalıştığın pencereye
;  yapıştırılır. Boşsa "Bu düğmeye mesaj ekle" çıkar. Çubuk odağı çalmaz.
;  Sağ tık / ⚙ -> saydamlık, konumu sıfırla, gizle
;  Ayarlar: ayarlar.ini [Ayar] Cubuk, CubukSaydam, CubukX, CubukY
; ============================================================

CubukAyarYukle() {
    AYAR.Cubuk := IniRead(AYAR_DOSYASI, "Ayar", "Cubuk", "1") = "1"
    s := IniRead(AYAR_DOSYASI, "Ayar", "CubukSaydam", "85")
    AYAR.CubukSaydam := IsNumber(s) ? Min(100, Max(20, Integer(s))) : 85
}

; çubuktaki düğmeler: her birinin kendi mesajları var  ->  mesajlar.txt'de [Çubuk+A] ...
; (Win+A gibi klavye kısayollarından ayrı; başta boştur, tıklayınca mesaj eklenir)
CubukHarfleri() => ["A", "B", "C", "G", "H", "T", "X", "Y"]
CubukAdlari() => Map("A", "Genel", "B", "Bonus", "C", "Çekim", "G", "Güvenlik", "H", "Hesap", "T", "Çerez", "X", "Oyun", "Y", "Yatırım")
CubukYazi(harf) => harf "  ·  " CubukAdlari()[harf]

CubukGrubu(harf) {
    hk := "cubuk_" StrLower(harf)
    for g in Gruplar
        if g.hk = hk
            return g
    return ""
}

CubukMesajSayisi(g) {
    n := 0
    if IsObject(g)
        for o in g.ogeler
            n += !o.sep
    return n
}

CubukGoster() {
    global CubukG, CubukDugmeler
    CubukKapat()
    t := AktifTema()
    ; +E0x08000000 = WS_EX_NOACTIVATE: tıklayınca odak çalışılan pencerede kalır
    cg := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 +Border", "Kısayol çubuğu")
    CubukG := cg, CubukDugmeler := Map()
    cg.BackColor := t.arka
    cg.MarginX := 4, cg.MarginY := 4

    ; ⋮ tutamaç: basılı tutup sürükle
    cg.SetFont("s11 bold c" t.soluk, "Segoe UI")
    tut := cg.Add("Text", "x4 y4 w14 h30 Center 0x200", "⋮")
    tut.OnEvent("Click", (*) => PostMessage(0xA1, 2, , , cg))      ; WM_NCLBUTTONDOWN, HTCAPTION

    ; kısayol harfleri
    cg.SetFont("s10 bold c" t.yazi, "Segoe UI")
    ; kayıtlı konum hangi ekrandaysa (1., 2., 3.) o ekranın ölçüleri kullanılır
    kx := IniRead(AYAR_DOSYASI, "Ayar", "CubukX", "")
    ky := IniRead(AYAR_DOSYASI, "Ayar", "CubukY", "")
    kayitli := IsNumber(kx) && IsNumber(ky) && (EkrandaMi(kx + 20, ky + 10) || EkrandaMi(kx + 60, ky + 10))
    if kayitli
        EkranAlani(kx + 20, ky + 10, &sl, &su, &sr, &sa)
    else
        MonitorGetWorkArea(MonitorGetPrimary(), &sl, &su, &sr, &sa)
    enFazla := Round((sr - sl) * 0.9)
    x := 22, y := 4, satir := 1, enGenis := 0
    for harf in CubukHarfleri() {
        g := CubukGrubu(harf), n := CubukMesajSayisi(g)
        ; boş düğme soluk, mesajı olan normal renkte
        d := cg.Add("Text", "x" x " y" y " h30 Center 0x200 Background" t.kutu " c" (n ? t.yazi : t.soluk), CubukYazi(harf))
        d.GetPos(, , &w)
        d.Move(, , w := w + 20)                   ; iki yanda boşluk
        d.OnEvent("Click", CubukTikla.Bind(harf))
        CubukDugmeler[d.Hwnd] := harf
        x += w + 4, enGenis := Max(enGenis, x)
    }

    ; ⏱ LiveChat sayacını başlat + ⚙ ayarlar (son satırın sonunda)
    cg.SetFont("s11 norm c" t.yazi, "Segoe UI")
    sy := cg.Add("Text", "x" x " y" y " w28 h30 Center 0x200 Background" t.kutu, "⏱")
    sy.OnEvent("Click", LiveChatSayacBaslat)
    x += 32
    cg.SetFont("s10 norm c" t.soluk, "Segoe UI")
    ay := cg.Add("Text", "x" x " y" y " w24 h30 Center 0x200", "⚙")
    enGenis := Max(enGenis, x + 28)
    tut.Move(, , , satir * 34 - 4)                      ; tutamaç tüm yüksekliği kaplasın
    ay.OnEvent("Click", (*) => CubukMenusu())
    cg.OnEvent("ContextMenu", (*) => CubukMenusu())

    ; konum: kayıtlıysa orası, değilse ekranın üst ortası
    gen := enGenis, yuk := satir * 34 + 4
    if !kayitli
        kx := sl + (sr - sl - gen) // 2, ky := su + 6
    cg.Show("NoActivate x" kx " y" ky " w" gen " h" yuk)
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", cg.Hwnd, "Int", 33, "Int*", 2, "Int", 4)  ; Win11: yuvarlak köşe
    WinSetTransparent(Round(AYAR.CubukSaydam * 255 / 100), cg)
}

CubukKapat() {
    global CubukG
    if IsObject(CubukG) {
        try CubukG.Destroy()
        CubukG := ""
    }
}

; mesaj eklenip kaydedilince: dolu harfler normal renk, boşlar soluk
CubukRenkGuncelle() {
    if !IsObject(CubukG)
        return
    t := AktifTema()
    for hwnd, harf in CubukDugmeler
        try GuiCtrlFromHwnd(hwnd).SetFont("c" (CubukMesajSayisi(CubukGrubu(harf)) ? t.yazi : t.soluk))
}

; kısayollar değişince / tema değişince yeniden kur
CubukYenile() {
    if AYAR.HasOwnProp("Cubuk") && AYAR.Cubuk
        CubukGoster()
}

CubukTikla(harf, *) {
    ToolTip(, , , 19)
    g := CubukGrubu(harf)
    if CubukMesajSayisi(g) {
        MenuGoster(g.hk)                       ; mesajları menü olarak aç, seçilen yapıştırılır
        return
    }
    m := Menu()
    m.Add(CubukAdlari()[harf] " düğmesinde henüz mesaj yok", (*) => 0)
    m.Disable(CubukAdlari()[harf] " düğmesinde henüz mesaj yok")
    m.Add()
    m.Add("+  Bu düğmeye mesaj ekle...", (*) => SetTimer(CubukMesajEkle.Bind(harf), -50))
    m.Show()
}

; Kısayol Yöneticisi'ni açar, [Çubuk+X] grubunu (yoksa oluşturup) seçer ve yeni mesaj ekler
CubukMesajEkle(harf) {
    global SeciliGrup
    g := CubukGrubu(harf)
    if !IsObject(g) {
        g := {ad: "Çubuk+" harf, hk: "cubuk_" StrLower(harf), ogeler: []}
        Gruplar.Push(g)
        KisayollariKaydet()
        DosyaKaydet()
    }
    SeciliGrup := g
    YoneticiAc()
    SekmeSec(1)
    OgeEkle(false)
    SB.SetText("  " CubukYazi(harf) " düğmesine yeni mesaj eklendi — metni yaz ve Kaydet'e bas")
}

; sürükleme bitince konumu kaydet (WM_EXITSIZEMOVE)
CubukTasindi(wParam, lParam, msg, hwnd) {
    if !IsObject(CubukG) || hwnd != CubukG.Hwnd
        return
    WinGetPos(&x, &y, , , CubukG)
    AyarYaz("CubukX", x), AyarYaz("CubukY", y)
}

; fare harfin üstündeyken: "Win+A  •  34 mesaj" ipucu (WM_MOUSEMOVE)
CubukIpucu(wParam, lParam, msg, hwnd) {
    global CubukIpucuSon
    if !IsObject(CubukG) || !CubukDugmeler.Has(hwnd) {
        if CubukIpucuSon
            CubukIpucuKapat()
        return
    }
    if hwnd = CubukIpucuSon
        return
    CubukIpucuSon := hwnd
    harf := CubukDugmeler[hwnd], n := CubukMesajSayisi(CubukGrubu(harf))
    ToolTip(CubukYazi(harf) "  •  " (n ? n " mesaj" : "boş — tıkla, mesaj ekle"), , , 19)
    SetTimer(CubukIpucuKapat, -1800)
}

CubukIpucuKapat() {
    global CubukIpucuSon := 0
    ToolTip(, , , 19)
}

CubukMenusu() {
    m := Menu()
    sm := Menu()
    for v in [100, 90, 80, 70, 60, 50, 40, 30] {
        sm.Add("%" v (v = 100 ? "  (saydam değil)" : ""), CubukSaydamlik.Bind(v))
        if v = AYAR.CubukSaydam
            sm.Check("%" v (v = 100 ? "  (saydam değil)" : ""))
    }
    m.Add("Saydamlık", sm)
    m.Add("Konumu sıfırla (üst orta)", (*) => (IniDelete(AYAR_DOSYASI, "Ayar", "CubukX"), IniDelete(AYAR_DOSYASI, "Ayar", "CubukY"), CubukGoster()))
    m.Add()
    m.Add("Kısayol Yöneticisi'ni aç", (*) => YoneticiAc())
    m.Add("Çubuğu gizle", (*) => CubukAcKapa(false))
    m.Show()
}

CubukSaydamlik(v, *) {
    AYAR.CubukSaydam := v
    AyarYaz("CubukSaydam", v)
    if IsObject(CubukG)
        WinSetTransparent(v >= 100 ? "Off" : Round(v * 255 / 100), CubukG)
    try AyarK["CubukSaydam"].Value := v
}

CubukAcKapa(acik?) {
    AYAR.Cubuk := IsSet(acik) ? acik : !AYAR.Cubuk
    AyarYaz("Cubuk", AYAR.Cubuk ? 1 : 0)
    if AYAR.Cubuk
        CubukGoster()
    else
        CubukKapat()
    try AyarK["Cubuk"].Value := AYAR.Cubuk ? 1 : 0
    try A_TrayMenu.%(AYAR.Cubuk ? "Check" : "Uncheck")%("Kısayol çubuğu")
}
