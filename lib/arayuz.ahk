; ============================================================
;  MESAJ YÖNETİCİSİ (ARAYÜZ)
;  Sol: ağaç (Kısayol › 📁 Klasör › alt klasör)
;  Sağ: seçili kısayol/klasörün içindekiler + düzenleyici
;  Klasör = etiketteki "klasör/ad" yazımı (menüde alt menü olur)
; ============================================================
GuiOlustur() {
    global
    G := Gui("+Resize +MinSize960x600", "Kısayol Yöneticisi")
    G.SetFont("s10", "Segoe UI")
    G.BackColor := "FFFFFF"

    ; ---- Dosya: alt menülerle sade ----
    mbIce := Menu()
    mbIce.Add("QuickTextPaste dosyasından (.ini)...", (*) => QtpIceAktar("dosya"))
    mbIce.Add("Panodaki QuickTextPaste metninden", (*) => QtpIceAktar("pano"))
    mbPaket := Menu()
    mbPaket.Add("Paket oluştur  (arkadaşına göndermek için)...", PaketOlustur)
    mbPaket.Add("Paket yükle / güncelle...", PaketYukle)
    mbDosya := Menu()
    mbDosya.Add("Mesaj paketi", mbPaket)
    mbDosya.Add("İçe aktar", mbIce)
    mbDosya.Add("Seçili kısayolu dışa aktar...", (*) => GrupDisaAktar())
    mbDosya.Add("QuickTextPaste için dışa aktar (.ini)...", QtpDisaAktar)
    mbDosya.Add()
    mbDosya.Add("Yedek klasörünü aç", (*) => YedekKlasoruAc())
    mbDosya.Add("Mesaj dosyasını Not Defteri'nde aç", (*) => Run('notepad.exe "' MESAJ_DOSYASI '"'))
    ; ---- Araçlar ----
    mbAraclar := Menu()
    mbAraclar.Add("Not defteri`tCtrl+Win+N", (*) => NotDefteriAc())
    mbAraclar.Add()
    mbAraclar.Add("Kodlar yardımı (%send_enter%, tarih...)", (*) => KodYardimi())
    mbAraclar.Add("Hata günlüğü", (*) => LogGoster())
    mbAraclar.Add()
    mbAraclar.Add("Win+G'yi düzelt (oyun çubuğu açılmasın)", (*) => WinGDuzelt())
    mbAraclar.Add("Programı yeniden başlat", (*) => Reload())
    mbDuzen := Menu()
    mbDuzen.Add("↶  Geri al`tCtrl+Z", (*) => GeriAl())
    mbDuzen.Add("↷  Yinele`tCtrl+Y", (*) => Yinele())
    mb := MenuBar()
    mb.Add("Dosya", mbDosya)
    mb.Add("Düzen", mbDuzen)
    mb.Add("Araçlar", mbAraclar)
    ; ---- Geçmiş: LiveChat'te açık sohbeti okuyup Not Defteri'nde göster (gecmis.ahk) ----
    mbGecmis := Menu()
    GecmisMenuYenile()
    mb.Add("Geçmiş (henüz tamamlanmadı)", mbGecmis)
    G.MenuBar := mb

    ; ---- sekmeler: Mesajlar | Ayarlar (aynı pencere) ----
    ; (Windows'un Tab kontrolü pencere büyüyünce içindekileri silip gösterdiği için
    ;  sekmeler iki düğme ile yapılıyor: içerik gizlenip gösteriliyor)
    G.SetFont("s10 bold")
    btnSekme1 := G.Add("Text", "x8 y6 w140 h30 Center 0x200", "Mesajlar")      ; 0x200 = dikey ortala
    btnSekme2 := G.Add("Text", "x+4 yp w140 h30 Center 0x200", "Ayarlar")
    ; Admin sekmesi her zaman açık (şifre / kilit yok)
    btnSekme3 := G.Add("Text", "x+4 yp w140 h30 Center 0x200", "Admin")
    ; "Yenilikler": sekme değil, tıklayınca güncelleme notları penceresi açılır (yenilikler.txt)
    btnYenilik := G.Add("Text", "x+4 yp w140 h30 Center 0x200", "🆕  Yenilikler")
    ; "Güncelleme": GitHub'da yeni sürüm var mı bakar; varsa «Yükle / İptal» sorar (guncelle.ahk)
    ; (sağ üst köşede durur; yeri pencere boyutuna göre ayarlanır)
    btnGuncelle := G.Add("Text", "x760 y6 w250 h30 Center 0x200", "⟳  Güncelleştirmeleri denetle")
    G.SetFont("s12 bold")
    txtUygulama := G.Add("Text", "x600 y8 w400 h26 Right", "Kısayol Yöneticisi")
    G.SetFont("s9 norm")
    txtSurum := TemaSoluk(G.Add("Text", "x800 y14 w60 h20 Right", ProgramSurumAdi()))   ; genel sürüm (ör. v1.0)
    G.SetFont("s11 norm")
    btnKilit := TemaSoluk(G.Add("Text", "x1110 y7 w30 h28 Center 0x200 Hidden", ""))   ; eski kilit simgesi (artık kullanılmıyor)
    G.SetFont("s10 norm")
    btnSekme1.OnEvent("Click", (*) => SekmeSec(1))
    btnSekme2.OnEvent("Click", (*) => SekmeSec(2))
    btnSekme3.OnEvent("Click", (*) => SekmeSec(3))
    btnYenilik.OnEvent("Click", (*) => YeniliklerGoster())
    btnGuncelle.OnEvent("Click", (*) => GuncellemeElle())
    onceki := KontrolSeti()

    ; ---- sol: ağaç ----
    txtGrup := G.Add("Text", "x10 y10 w260", "Kısayollar")
    AgacIL := IL_Create(2)
    IL_Add(AgacIL, "shell32.dll", 1)      ; kısayol (belge simgesi)
    IL_Add(AgacIL, "shell32.dll", 4)      ; klasör (sarı klasör)
    tv := G.Add("TreeView", "x10 y32 w260 h400 ImageList" AgacIL)
    ; ---- sol: çubuk bölmesi (ağacın yanında) ----
    txtCubuk := G.Add("Text", "x278 y10 w100", "Çubuk")
    lvCubuk := G.Add("ListView", "x278 y32 w100 h400 -Hdr -Multi +LV0x10000", ["Çubuk"])
    lvCubuk.OnEvent("Click", (ctrl, row) => (row ? CubukGrupSec(row) : 0))
    ; ---- sol: notlar bölmesi (spor bahisleri vb. bilgi notları; Ara ile bulunur) ----
    txtNot := G.Add("Text", "x386 y10 w70", "Notlar")
    btnNotEkle := G.Add("Button", "x460 y6 w26 h24", "+")
    lvNot := G.Add("ListView", "x386 y32 w100 h400 -Hdr -Multi +LV0x10000", ["Notlar"])
    lvNot.OnEvent("Click", (ctrl, row) => (row ? NotGrupSec(row) : 0))
    lvNot.OnEvent("ContextMenu", NotSagTik)
    btnNotEkle.OnEvent("Click", (*) => NotEkle())
    btnGrupEkle := G.Add("Button", "w88 h28", "+ Kısayol")
    btnGrupDuz  := G.Add("Button", "w88 h28", "Değiştir")
    btnGrupSil  := G.Add("Button", "w180 h28", "Kısayolu sil")
    btnTumSil   := G.Add("Button", "w180 h28", "Tüm kısayolları sil")

    ; ---- üst: arama + adres ----
    txtAra := G.Add("Text", , "Ara:")
    ; nerede aranacak: Kısayollar | Çubuk | Notlar | Tümü
    ddAraYer := G.Add("DropDownList", "w110 Choose1", ["Kısayollar", "Çubuk", "Notlar", "Tüm yerlerde"])
    edAra  := G.Add("Edit")
    txtAdres := G.Add("Text", "Right", "Güncel adres:")
    edAdres  := G.Add("Edit")
    btnAdres := G.Add("Button", , "Güncelle")

    ; ---- konum çubuğu ----
    btnUst   := G.Add("Button", , "⬆ Üst klasör")
    G.SetFont("s10 bold", "Segoe UI")
    txtKonum := G.Add("Text", "w500", "")
    G.SetFont("s10 norm", "Segoe UI")

    ; ---- liste ----
    ListeIL := IL_Create(2)
    IL_Add(ListeIL, "shell32.dll", 4)     ; 1: klasör
    IL_Add(ListeIL, "shell32.dll", 1)     ; 2: mesaj
    ; NoSort: başlığa tıklayınca satırlar yer değiştirmesin (satır sırası Satirlar listesiyle aynı kalmalı,
    ; yoksa çift tıklayınca / sağ tıklayınca / sürükleyince yanlış klasör ya da mesaj açılıyordu)
    lv := G.Add("ListView", "-Multi Grid NoSort +LV0x10000", ["#", "Kısayol", "Klasör", "Etiket", "Mesaj"])
    lv.SetImageList(ListeIL)

    btnYeni   := G.Add("Button", "w110 h30", "+ Yeni mesaj")
    btnKlasor := G.Add("Button", "w100 h30", "+ Klasör")
    btnAyrac  := G.Add("Button", "w90 h30", "+ Ayraç")
    btnYukari := G.Add("Button", "w40 h30", "▲")
    btnAsagi  := G.Add("Button", "w40 h30", "▼")
    btnSil    := G.Add("Button", "w70 h30", "Sil")
    btnDene   := G.Add("Button", "w120 h30", "Panoya kopyala")
    btnRenk   := G.Add("Button", "w100 h30", "Renk…")
    G.SetFont("s10 bold", "Segoe UI")
    btnKaydet := G.Add("Button", "w120 h30", "Kaydet")
    G.SetFont("s10 norm", "Segoe UI")

    ; ---- düzenleyici ----
    txtEtiket := G.Add("Text", , "Etiket (menüde görünen ad)")
    edEtiket  := G.Add("Edit")
    txtKlasor := G.Add("Text", , "Klasör (yaz ya da seç)")
    cbKlasor  := G.Add("ComboBox")
    txtTasi   := G.Add("Text", , "Kısayol grubu")
    ddTasi    := G.Add("DropDownList")
    txtMetin  := G.Add("Text", , "Mesaj metni")
    edMetin   := G.Add("Edit", "Multi WantReturn VScroll")
    MesajKontrol := YeniKontroller(onceki)
    onceki := KontrolSeti()
    AyarSekmesiOlustur()
    AyarKontrol := YeniKontroller(onceki)
    onceki := KontrolSeti()
    AdminSekmesiOlustur()
    AdminKontrol := YeniKontroller(onceki)
    SB := TemaDurumCubugu(G)                 ; durum çubuğu (temaya uyan, tema.ahk)
    for c in [btnSekme1, btnSekme2, btnSekme3, btnYenilik, btnGuncelle]
        TemaAtla[c.Hwnd] := true
    TemaBaslik(txtUygulama)
    SekmeSec(1)
    for k in ["UykuDurum", "U_Sonuc", "U_NtfyDurum"]          ; rengi kendisi değişenler
        TemaAtla[AyarK[k].Hwnd] := true
    TemaSoluk(AyarK["U_Zaman"]), TemaSoluk(AyarK["U_Metin"])
    TemaUygula(G)
    SekmeRenkle()
    PencereSimgesi(G)

    tv.OnEvent("ItemSelect", AgacSecildi)
    tv.OnEvent("ContextMenu", AgacSagTik)
    btnGrupEkle.OnEvent("Click", (*) => GrupEkle())
    btnGrupDuz.OnEvent("Click", (*) => GrupDegistir())
    btnGrupSil.OnEvent("Click", (*) => GrupSil())
    btnTumSil.OnEvent("Click", (*) => TumGruplariSil())
    edAra.OnEvent("Change", (*) => ListeDoldur())
    ddAraYer.OnEvent("Change", (*) => (ListeDoldur(), edAra.Focus()))
    btnAdres.OnEvent("Click", (*) => AdresGuncelle())
    btnUst.OnEvent("Click", (*) => UstKlasoreCik())
    lv.OnEvent("ItemSelect", SatirSecildi)
    lv.OnEvent("DoubleClick", SatirCiftTik)
    lv.OnEvent("ContextMenu", ListeSagTik)
    lv.OnNotify(-12, ListeCizim)          ; NM_CUSTOMDRAW -> klasör satırları sarı
    lv.OnNotify(-109, ListeSurukle)       ; LVN_BEGINDRAG -> mesajı fareyle sürükleyip taşı
    btnYeni.OnEvent("Click", (*) => OgeEkle(false))
    btnKlasor.OnEvent("Click", (*) => KlasorEkle())
    btnAyrac.OnEvent("Click", (*) => OgeEkle(true))
    btnYukari.OnEvent("Click", (*) => OgeTasi(-1))
    btnAsagi.OnEvent("Click", (*) => OgeTasi(1))
    btnSil.OnEvent("Click", (*) => OgeSil())
    btnDene.OnEvent("Click", (*) => PanoyaKopyala())
    btnRenk.OnEvent("Click", (*) => RenkMenusu())
    btnKaydet.OnEvent("Click", (*) => DosyaKaydet())
    edEtiket.OnEvent("Change", (*) => AlanDegisti())
    edMetin.OnEvent("Change", (*) => AlanDegisti())
    cbKlasor.OnEvent("Change", (*) => (cbKlasor.Value ? KlasorAlaniUygula() : 0))
    cbKlasor.OnEvent("LoseFocus", (*) => KlasorAlaniUygula())
    ddTasi.OnEvent("Change", (*) => GrubaTasi())
    G.OnEvent("Size", Yerlestir)
    G.OnEvent("Close", Kapaniyor)

    SetTimer(UykuTik, 1000)               ; uyku modu: geri sayım + okuma + durum
    HotIfWinActive("ahk_id " G.Hwnd)
    Hotkey("^s", (*) => DosyaKaydet())
    Hotkey("^f", (*) => edAra.Focus())
    Hotkey("^n", (*) => OgeEkle(false))
    Hotkey("^z", (*) => GeriAl())
    Hotkey("^y", (*) => Yinele())
    Hotkey("^+z", (*) => Yinele())
    HotIf()
}

YoneticiAc() {
    GrupListesiDoldur(SeciliGrupNo())
    if edAdres.Value = ""
        edAdres.Value := KayitliAdres()
    EkrandaGoster(G, "w1150 h790")
    BaslikGuncelle()
}

Yerlestir(g, mm, w, h) {
    if mm = -1
        return
    altB := 26
    u := 34                                  ; sekme başlıklarının yüksekliği
    h -= u
    ; sol taraf da pencereyle büyür (en az 370 px, genişliğin ~%30'u)
    lw := Max(440, Round(w * 0.34)), rx := lw + 20, rw := w - rx - 12
    cw := Max(110, Round((lw - 16) * 0.27)), tvW := lw - 2 * cw - 16   ; ağaç | çubuk | notlar
    cx := 10 + tvW + 8, nx := cx + cw + 8
    gx := w - 12 - 250                       ; «Güncelleştirmeleri denetle» düğmesi en sağda
    btnGuncelle.Move(gx, 6)
    ux := 594                                ; sekmelerin (Yenilikler dahil) üstüne binmesin
    txtSurum.Move(gx - 70, 15)               ; sürüm: düğmenin hemen solunda
    txtUygulama.Move(ux, 10, Max(gx - 76 - ux, 1))
    txtUygulama.Visible := gx - 76 - ux >= 170   ; dar pencerede başlık sığmazsa gizlenir
    btnKilit.Move(w - 42, 7)
    SB.Yerlestir(w, h + u)
    txtGrup.Move(10, u + 10, tvW)
    tv.Move(10, u + 32, tvW, h - 32 - altB - 116)
    txtCubuk.Move(cx, u + 10, cw)
    lvCubuk.Move(cx, u + 32, cw, h - 32 - altB - 116)
    lvCubuk.ModifyCol(1, cw - 6)
    txtNot.Move(nx, u + 10, cw - 32), btnNotEkle.Move(nx + cw - 26, u + 5, 26, 24)
    lvNot.Move(nx, u + 32, cw, h - 32 - altB - 116)
    lvNot.ModifyCol(1, cw - 6)
    by := u + h - altB - 110
    yar := (lw - 6) // 2
    btnGrupEkle.Move(10, by, yar, 30), btnGrupDuz.Move(16 + yar, by, yar, 30)
    btnGrupSil.Move(10, by + 36, lw, 30)
    btnTumSil.Move(10, by + 72, lw, 30)

    ; üst satır: [Ara: (yer) (kutu)]  ......  [Güncel adres: (kutu) (Güncelle)]  — sağdan sola yerleşir, üst üste binmez
    ara0 := rx + 158                                  ; arama kutusunun başladığı yer
    adresW := 250, etiketW := 96
    bos := (rx + rw - 90 - 6 - adresW - 6 - etiketW - 12) - ara0   ; arama kutusuna kalan genişlik
    if bos < 140                                       ; dar pencere: önce adres kutusu daralır
        adresW := Max(150, adresW - (140 - bos)), bos := (rx + rw - 90 - 6 - adresW - 6 - etiketW - 12) - ara0
    btnAdres.Move(rx + rw - 90, u + 5, 90, 28)
    edAdres.Move(rx + rw - 90 - 6 - adresW, u + 7, adresW)
    txtAdres.Move(rx + rw - 90 - 6 - adresW - 6 - etiketW, u + 10, etiketW)
    txtAra.Move(rx, u + 10), ddAraYer.Move(rx + 36, u + 6, 116)
    edAra.Move(ara0, u + 7, Max(80, Min(360, bos)))

    btnUst.Move(rx, u + 40, 110, 28)
    txtKonum.Move(rx + 120, u + 45, rw - 120)

    edH := Max(150, Round((h - 140) * 0.38))
    lvTop := u + 74
    lvH := h - 74 - 44 - edH - altB - 70
    lv.Move(rx, lvTop, rw, lvH)
    ListeKolonlari(rw)

    y := lvTop + lvH + 8, x := rx
    ; listenin altı: düzenleme düğmeleri
    for c in [btnAyrac, btnYukari, btnAsagi, btnSil, btnRenk] {
        c.GetPos(, , &cw)
        c.Move(x, y), x += cw + 6
    }

    y += 42
    kw := 210
    txtEtiket.Move(rx, y), txtKlasor.Move(rx + rw - 2 * kw - 10, y), txtTasi.Move(rx + rw - kw, y)
    edEtiket.Move(rx, y + 20, rw - 2 * kw - 22)
    cbKlasor.Move(rx + rw - 2 * kw - 10, y + 20, kw)
    ddTasi.Move(rx + rw - kw, y + 20, kw)
    y += 56
    txtMetin.Move(rx, y)
    altY := u + h - altB - 40                 ; en alttaki düğme sırası
    edMetin.Move(rx, y + 20, rw, altY - (y + 20) - 8)
    x := rx
    for c in [btnYeni, btnKlasor, btnDene] {
        c.GetPos(, , &cw)
        c.Move(x, altY), x += cw + 6
    }
    btnKaydet.Move(rx + rw - 120, altY, 120, 30)
    OranliYerlestir(w)                       ; Ayarlar + Admin: genişliğe orantılı
    AdminYerlestir(w, u + h)
    DllCall("RedrawWindow", "Ptr", G.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x485)   ; büyütünce kaybolmasın
}


; Ayarlar ve Admin sekmeleri: tasarım düzeni (1150 px) bozulmadan pencerenin ORTASINA yerleşir.
; (Eskiden her şey genişliğe orantılı uzatılıyordu; büyük pencerede düğmeler, kutular ve
;  kaydırıcılar gerilip kötü görünüyordu.) Boyutlar hep aynı kalır, sadece yatayda ortalanır.
; Link bölümü ve Kilitle düğmesi AdminYerlestir'de ayrıca (tam genişlikte) yerleşir.
OranliYerlestir(w) {
    static orijinal := Map(), TASARIM := 1150, sonKayma := -1
    if !orijinal.Count {
        haric := Map()
        for k, c in AdminSag
            try haric[c.Hwnd] := true
        for hwnd in LinkHwnd
            haric[hwnd] := true
        try haric[LinkBtn.Hwnd] := true

        for liste in [AyarKontrol, AdminKontrol]
            for c in liste {
                if haric.Has(c.Hwnd)
                    continue
                c.GetPos(&x)
                orijinal[c.Hwnd] := [c, x]
            }
    }
    kayma := Max(0, (w - TASARIM) // 2)
    if kayma = sonKayma
        return
    sonKayma := kayma
    for hwnd, o in orijinal
        try o[1].Move(o[2] + kayma)
}

; Admin sekmesi: sağ sütun (linkler) pencereyle birlikte büyür / küçülür
AdminYerlestir(w, h) {
    if !IsSet(AdminSag) || !AdminSag.Has("kutu")
        return
    S := AdminSag, ust := AdminSagUst
    S["kilit"].Move(Max(996, w - 16 - 140), 50)
    LinkBtn.Move(16, , w - 32)
    ; Ayarlar › link bölümü: düğmenin altından pencerenin altına kadar, tam genişlik
    alt := Max(h - 26 - 12, ust + 260)
    kx := 16, kw := w - 32
    S["kutu"].Move(kx, ust, kw, alt - ust)
    RX := kx + 16, RW := kw - 32
    ; üst sıra: Linkler | Mail adresleri  ...bilgi...  [↻ Yenile] [Mesaja git]
    S["fLink"].Move(RX, ust + 26), S["fMail"].Move(RX + 154, ust + 26)
    S["git"].Move(RX + RW - 170, ust + 25, 170, 30), S["yenile"].Move(RX + RW - 170 - 8 - 110, ust + 25, 110, 30)
    S["bilgi"].Move(RX + 320, ust + 32, Max(60, RW - 320 - 296))
    ; alt: başlık + tek sıra  Eski [....]  Yeni [....]  [✔ Tümünü değiştir]
    ey := alt - 42, hy := ey - 36
    S["liste"].Move(RX, ust + 62, RW, hy - ust - 70)
    LinkKolonlari(S["liste"], RW)
    S["baslik"].Move(RX, hy, RW), S["cizgi"].Move(RX, hy + 21, RW)
    kutuW := (RW - 44 - 44 - 170 - 3 * 12) // 2
    S["eskiT"].Move(RX, ey + 4, 40), S["eski"].Move(RX + 44, ey, kutuW)
    x2 := RX + 44 + kutuW + 12
    S["yeniT"].Move(x2, ey + 4, 40), S["yeni"].Move(x2 + 44, ey, kutuW)
    S["degistir"].Move(RX + RW - 170, ey - 3, 170, 32)
}

; linkler listesi sütunları: Kısayol | Tür | Klasör | Link / mail
LinkKolonlari(lv, w) {
    kw := Max(140, Round(w * 0.25))
    lv.ModifyCol(1, 70), lv.ModifyCol(2, kw), lv.ModifyCol(3, w - 70 - kw - 25)
}

; Linkler / Mail adresleri görünümü arasında geçiş
LinkFiltreSec(tur) {
    global LinkFiltre := tur
    AyarK["L_Eski"].Value := "", AyarK["L_Yeni"].Value := ""
    LinkListesiDoldur()
}

ListeKolonlari(rw := 0) {
    if !rw
        lv.GetPos(, , &rw)
    arama := Trim(edAra.Value) != ""
    kw := arama ? 150 : 0
    lv.ModifyCol(1, 48), lv.ModifyCol(2, 62), lv.ModifyCol(3, kw), lv.ModifyCol(4, 190)
    lv.ModifyCol(5, Max(100, rw - 48 - 62 - kw - 190 - 25))
}

BaslikGuncelle() {
    G.Title := "Kısayol Yöneticisi" (Kirli ? "  —  kaydedilmemiş değişiklik var" : "")
}

KirliYap() {
    global Kirli := true
    BaslikGuncelle()
    SB.SetText("  Değişiklik yapıldı — kaydetmek için Ctrl+S")
}

Ayni(a, b) => IsObject(a) && IsObject(b) && ObjPtr(a) = ObjPtr(b)

AyracYazisi() => "━━━━━━━━━━━━━━━━  ayraç  ━━━━━━━━━━━━━━━━"

Onizleme(t) => RegExReplace(t, "\s+", " ")

; "Kısayollar" başlığında toplam kısayol ve mesaj sayısı
ToplamGuncelle() {
    n := 0, ayrac := 0
    for gr in Gruplar {
        if NotMu(gr)
            continue
        n += SubStr(gr.hk, 1, 6) != "cubuk_"
        for o in gr.ogeler
            ayrac += o.sep
    }
    ; QuickTextPaste ayraçları da satır olarak sayar (mesaj + ayraç = QTP'deki toplam)
    txtGrup.Value := n " kısayol  ·  " MesajSayisi() " mesaj"        ; ayraç ayrıntısı alttaki durum çubuğunda
    try SB.SetText("   " n " kısayol  ·  " MesajSayisi() " mesaj  (" ayrac " ayraç dahil)", 2)
}

; ------------------------------------------------------------
;  Klasör yardımcıları (etiket "a/b/ad" -> yol "a/b", ad "ad")
; ------------------------------------------------------------
YolAyir(o) {
    if o.sep
        return [YolTemizle(o.etiket), ""]
    p := InStr(o.etiket, "/", , -1)
    if !p
        return ["", Trim(o.etiket)]
    return [YolTemizle(SubStr(o.etiket, 1, p - 1)), Trim(SubStr(o.etiket, p + 1))]
}

YolTemizle(yol) {
    s := ""
    for p in StrSplit(yol, "/")
        if Trim(p) != ""
            s .= (s = "" ? "" : "/") Trim(p)
    return s
}

OgeYolu(o) => YolAyir(o)[1]

EtiketKur(yol, ad, sep := false) => sep ? yol : (yol = "" ? ad : yol "/" ad)

YolIcinde(p, yol) => (yol = "") || (p == yol) || (SubStr(p, 1, StrLen(yol) + 1) == yol "/")

UstYol(yol) => InStr(yol, "/") ? SubStr(yol, 1, InStr(yol, "/", , -1) - 1) : ""

SonParca(yol) => InStr(yol, "/") ? SubStr(yol, InStr(yol, "/", , -1) + 1) : yol

; bir kısayoldaki bütün klasör yolları (ilk görüldükleri sırayla)
Klasorler(g) {
    liste := [], gorulen := Map()
    for o in g.ogeler {
        p := OgeYolu(o), parca := ""
        if p = ""
            continue
        for s in StrSplit(p, "/") {
            parca .= (parca = "" ? "" : "/") s
            if !gorulen.Has(parca)
                gorulen[parca] := true, liste.Push(parca)
        }
    }
    return liste
}

KlasordekiMesajSayisi(g, yol) {
    n := 0
    for o in g.ogeler
        if !o.sep && YolIcinde(OgeYolu(o), yol)
            n++
    return n
}

; sayılar QuickTextPaste gibi: ayraçlar da birer satır (kısayol) sayılır
GrupMesajSayisi(g) => g.ogeler.Length

; ------------------------------------------------------------
;  AĞAÇ
; ------------------------------------------------------------
SeciliGrupNo() {
    for i, g in Gruplar
        if Ayni(g, SeciliGrup)
            return i
    return Gruplar.Length ? 1 : 0
}

; eski adıyla korunuyor: kısayol listesini (ağacı) baştan kurar
GrupListesiDoldur(sec := 1) {
    global SeciliGrup, SeciliYol
    if sec > Gruplar.Length
        sec := Gruplar.Length
    SeciliGrup := sec >= 1 ? Gruplar[sec] : ""
    SeciliYol := ""
    Yenile()
}

; aynı grup ve öğe seçili kalarak yenile
GrupListesiDoldurKoru(g, oge := "") {
    global SeciliGrup, SeciliYol
    if !Ayni(g, SeciliGrup)
        SeciliYol := ""
    SeciliGrup := g
    Yenile(oge)
}

Yenile(secilecek := "") {
    AgacDoldur()
    ddTasi.Delete()
    for g in Gruplar
        ddTasi.Add([g.ad])
    ToplamGuncelle()
    ListeDoldur(secilecek)
}

AgacDoldur() {
    global TvMap, AgacYukleniyor, SeciliYol
    AgacYukleniyor := true
    tv.Opt("-Redraw")
    tv.Delete()
    TvMap := Map(), secId := 0, grupId := 0
    for g in Gruplar {
        if SubStr(g.hk, 1, 6) = "cubuk_" || NotMu(g)   ; çubuk ve notlar ayrı bölmelerde
            continue
        gid := tv.Add(g.ad "   (" GrupMesajSayisi(g) " mesaj)" (AYAR.KisayolKapali ? "   ⛔ kapalı" : ""), 0, "Icon1")
        TvMap[gid] := {g: g, yol: ""}
        dugum := Map("", gid)
        if Ayni(g, SeciliGrup)
            grupId := gid, secId := (SeciliYol = "") ? gid : 0
        for p in Klasorler(g) {
            kid := tv.Add(SonParca(p) "   (" KlasordekiMesajSayisi(g, p) ")", dugum[UstYol(p)], "Icon2")
            dugum[p] := kid
            TvMap[kid] := {g: g, yol: p}
            if Ayni(g, SeciliGrup) && p == SeciliYol
                secId := kid
        }
    }
    if !secId && grupId {             ; açık klasör artık yoksa kısayolun en üstüne dön
        secId := grupId
        SeciliYol := ""
    }
    if secId
        tv.Modify(secId, "Select Vis")
    if grupId
        tv.Modify(grupId, "Expand")
    tv.Opt("+Redraw")
    AgacYukleniyor := false
    try CubukListeDoldur()
    try NotListeDoldur()
}

; ---------- sol: notlar bölmesi ----------
NotGruplari() {
    liste := []
    for g in Gruplar
        if NotMu(g)
            liste.Push(g)
    ; alfabetik sırala
    loop liste.Length - 1 {
        i := A_Index
        loop liste.Length - i
            if StrCompare(NotAdi(liste[A_Index]), NotAdi(liste[A_Index + 1]), "Locale") > 0 {
                t := liste[A_Index], liste[A_Index] := liste[A_Index + 1], liste[A_Index + 1] := t
            }
    }
    return liste
}

NotListeDoldur() {
    global NotSatirlari := NotGruplari()
    lvNot.Opt("-Redraw")
    lvNot.Delete()
    sec := 0, toplam := 0
    for i, gr in NotSatirlari {
        n := GrupMesajSayisi(gr), toplam += n
        lvNot.Add(, NotAdi(gr) "  (" n ")")
        if Ayni(gr, SeciliGrup)
            sec := i
    }
    if !NotSatirlari.Length
        lvNot.Add(, "+ ile not ekle")
    if sec
        lvNot.Modify(sec, "Select Focus Vis")
    lvNot.Opt("+Redraw")
    txtNot.Value := "Notlar" (toplam ? "  (" toplam ")" : "")
}

NotGrupSec(row) {
    global SeciliGrup, SeciliYol
    if row > NotSatirlari.Length {
        NotEkle()
        return
    }
    SeciliGrup := NotSatirlari[row], SeciliYol := ""
    AramaYeriAyarla(3)
    if edAra.Value != ""
        edAra.Value := ""
    AgacDoldur()
    ListeDoldur()
    SB.SetText("  Not: " NotAdi(SeciliGrup) "  —  + Yeni mesaj ile not ekle · Ctrl+F ile bütün notlarda ara")
}

; başlık sor (yeni not / yeniden adlandırma)
NotBaslikSor(baslik, varsayilan := "", haric := "") {
    Varmi(t) {
        t := Trim(RegExReplace(t, "[\[\]\r\n]"))
        return GrupVarMi(KisayolCevir("Not+" t), haric) ? "'" t "' adında bir not zaten var" : ""
    }
    ad := MetinSor(baslik, "Notlar bölmesinde görünecek başlık.", "📝", varsayilan, varsayilan = "" ? "Oluştur" : "Kaydet", Varmi, "ör. Futbol, Basketbol, Canlı bahis kuralları")
    return Trim(RegExReplace(ad, "[\[\]\r\n]"))
}

NotEkle() {
    ad := NotBaslikSor("Yeni not")
    if ad = ""
        return
    GeriAlKaydet()
    g := {ad: "Not+" ad, hk: KisayolCevir("Not+" ad), ogeler: []}
    Gruplar.Push(g)
    GrupListesiDoldur(Gruplar.Length)
    KirliYap()
    SB.SetText("  📝 '" ad "' notu oluşturuldu  —  + Yeni mesaj ile içine yaz, sonra Kaydet")
}

NotAdlandir(g) {
    ad := NotBaslikSor("Notu yeniden adlandır", NotAdi(g), g)
    if ad = ""
        return
    GeriAlKaydet()
    g.ad := "Not+" ad, g.hk := KisayolCevir(g.ad)
    GrupListesiDoldurKoru(g)
    KirliYap()
}

NotSil(g) {
    global SeciliGrup := g, SeciliYol := ""
    GrupSil()
}

NotSagTik(ctrl, row, *) {
    m := Menu()
    m.Add("+  Yeni not...", (*) => NotEkle())
    if row && row <= NotSatirlari.Length {
        g := NotSatirlari[row]
        m.Add()
        m.Add("✏  Yeniden adlandır...", (*) => NotAdlandir(g))
        m.Add("🗑  Notu sil", (*) => NotSil(g))
    }
    m.Show()
}

; ---------- sol: çubuk bölmesi (A B C ... her harfin kendi mesajları) ----------
CubukListeDoldur() {
    lvCubuk.Opt("-Redraw")
    lvCubuk.Delete()
    sec := 0
    for i, harf in CubukHarfleri() {
        g := CubukGrubu(harf), n := CubukMesajSayisi(g)
        lvCubuk.Add(, CubukYazi(harf) (n ? "  (" n ")" : ""))
        if IsObject(g) && Ayni(g, SeciliGrup)
            sec := i
    }
    if sec
        lvCubuk.Modify(sec, "Select Focus Vis")
    lvCubuk.Opt("+Redraw")
}

; çubuktaki bir harfe tıklanınca: o harfin mesajlarını sağda göster (grup yoksa boş oluşturur)
CubukGrupSec(row) {
    global SeciliGrup, SeciliYol
    harf := CubukHarfleri()[row]
    g := CubukGrubu(harf)
    if !IsObject(g) {
        g := {ad: "Çubuk+" harf, hk: "cubuk_" StrLower(harf), ogeler: []}
        Gruplar.Push(g)
        KisayollariKaydet()
    }
    SeciliGrup := g, SeciliYol := ""
    AramaYeriAyarla(2)
    if edAra.Value != ""
        edAra.Value := ""
    AgacDoldur()
    ListeDoldur()
    SB.SetText("  Çubuk: " CubukYazi(harf) "  —  + Yeni mesaj ile bu düğmeye mesaj ekleyebilirsin")
}

AgacSecildi(ctrl, id) {
    global SeciliGrup, SeciliYol
    if AgacYukleniyor
        return
    ; Ağaç yeniden kurulurken (klasöre çift tıklayınca vb.) Windows ara seçimler bildirir; bu bildirimler
    ; kurulum BİTTİKTEN sonra işlenince eski bir düğümün id'siyle gelip BAŞKA klasörü açıyordu.
    ; Bu yüzden gelen id'ye değil, ağaçta şu an gerçekten seçili olan düğüme bakılır.
    id := tv.GetSelection()
    if !id || !TvMap.Has(id)
        return
    v := TvMap[id]
    if Ayni(v.g, SeciliGrup) && v.yol == SeciliYol && edAra.Value = ""   ; zaten açık olan yer: liste yeniden kurulmaz
        return
    SeciliGrup := v.g
    SeciliYol := v.yol
    AramaYeriAyarla(1)
    if edAra.Value != ""
        edAra.Value := ""
    ListeDoldur()
}

KlasoreGit(g, yol, secilecek := "") {
    global SeciliGrup, SeciliYol
    SeciliGrup := g, SeciliYol := yol
    if edAra.Value != ""
        edAra.Value := ""
    AgacDoldur()
    ListeDoldur(secilecek)
}

UstKlasoreCik() {
    if IsObject(SeciliGrup) && SeciliYol != ""
        KlasoreGit(SeciliGrup, UstYol(SeciliYol), SeciliYol)
}

AgacSagTik(ctrl, id, *) {
    if !id || !TvMap.Has(id)
        return
    v := TvMap[id]
    if v.yol = ""
        return
    KlasorMenusu(v.g, v.yol)
}

KlasorMenusu(g, yol) {
    m := Menu()
    m.Add("📂 Aç", (*) => KlasoreGit(g, yol))
    m.Add("✏ Yeniden adlandır...", (*) => KlasorAdlandir(g, yol))
    m.Add()
    m.Add("Klasörü kaldır (mesajlar dışarı çıkar)", (*) => KlasorKaldir(g, yol, false))
    m.Add("Klasörü ve içindeki mesajları sil", (*) => KlasorKaldir(g, yol, true))
    m.Show()
}

; ------------------------------------------------------------
;  LİSTE
;  satır: {tur:"oge", g, i}  ya da  {tur:"klasor", g, yol}
; ------------------------------------------------------------
; arama: grup seçilen yerde mi?  1 kısayollar, 2 çubuk, 3 notlar, 4 tümü
AramaYerinde(g, yer) {
    if yer = 4
        return true
    tur := NotMu(g) ? 3 : SubStr(g.hk, 1, 6) = "cubuk_" ? 2 : 1
    return tur = yer
}

; arama: yazılan kelimelerin hepsi etikette ya da metinde geçiyor mu (büyük/küçük harf, Türkçe harfler dahil)
AramaEslesir(o, kelimeler) {
    s := o.etiket " " o.metin
    for k in kelimeler
        if k != "" && !InStr(s, k, "Locale")
            return false
    return true
}

; sol bölmede bir yer seçilince arama yeri de oraya geçer
AramaYeriAyarla(yer) {
    try {
        if ddAraYer.Value != 4
            ddAraYer.Value := yer
    }
}

ListeDoldur(secilecek := "") {
    global Satirlar, SeciliOge
    ara := Trim(edAra.Value)
    lv.Opt("-Redraw"), lv.Delete()
    Satirlar := [], secRow := 0
    ListeKolonlari()

    if ara != "" {
        yer := ddAraYer.Value                ; 1 kısayollar, 2 çubuk, 3 notlar, 4 tümü
        kelimeler := StrSplit(RegExReplace(ara, "\s+", " "), " ")
        for g in Gruplar {
            if !AramaYerinde(g, yer)
                continue
            for i, o in g.ogeler {
                if o.sep || !AramaEslesir(o, kelimeler)
                    continue
                ya := YolAyir(o)
                lv.Add("Icon2", "", g.ad, ya[1], ya[2], Onizleme(o.metin))
                Satirlar.Push({tur: "oge", g: g, i: i})
                if Ayni(o, secilecek)
                    secRow := Satirlar.Length
            }
        }
        yerAd := ["Kısayollarda", "Çubukta", "Notlarda", "Tüm yerlerde"][yer]
        txtKonum.Value := "Arama sonuçları  —  " yerAd
        btnUst.Enabled := false
        SB.SetText("  " yerAd " " Satirlar.Length " sonuç bulundu" (Satirlar.Length || yer = 4 ? "" : "   ·   başka yerde aramak için Ara kutusunun solundaki listeden 'Tüm yerlerde' seç"))
    } else if IsObject(SeciliGrup) {
        g := SeciliGrup, n := 0, gosterilen := Map(), sonSep := true
        onek := SeciliYol = "" ? "" : SeciliYol "/"
        for i, o in g.ogeler {
            p := OgeYolu(o)
            if p == SeciliYol {
                if o.sep && sonSep
                    continue                ; menüdeki gibi: art arda / en baştaki ayraç gösterilmez
                sonSep := o.sep
                if o.sep
                    lv.Add("Icon99", "", g.ad, p, "", AyracYazisi())
                else
                    lv.Add("Icon2", ++n, g.ad, p, YolAyir(o)[2], Onizleme(o.metin))
                Satirlar.Push({tur: "oge", g: g, i: i})
                if Ayni(o, secilecek)
                    secRow := Satirlar.Length
            } else if YolIcinde(p, SeciliYol) && p != "" {
                alt := onek StrSplit(SubStr(p, StrLen(onek) + 1), "/")[1]
                if gosterilen.Has(alt)
                    continue
                gosterilen[alt] := true
                sonSep := false
                lv.Add("Icon1", ++n, g.ad, UstYol(alt), "📁 " SonParca(alt)
                    , KlasordekiMesajSayisi(g, alt) " mesaj  —  açmak için çift tıkla")
                Satirlar.Push({tur: "klasor", g: g, yol: alt})
                if (Type(secilecek) = "String" && secilecek != "" && secilecek == alt)
                    secRow := Satirlar.Length
            }
        }
        txtKonum.Value := g.ad . (SeciliYol = "" ? "" : "  ›  📁 " StrReplace(SeciliYol, "/", "  ›  📁 "))
        btnUst.Enabled := SeciliYol != ""
        DurumYaz()
    } else {
        txtKonum.Value := ""
        btnUst.Enabled := false
    }
    lv.Opt("+Redraw")
    SeciliOge := ""
    if secRow {
        lv.Modify(secRow, "Select Focus Vis")
        SatirYukle(secRow)
    } else
        EditorTemizle()
}

DurumYaz() {
    if !IsObject(SeciliGrup)
        return
    m := 0, a := 0
    for o in SeciliGrup.ogeler {
        if o.sep
            a++
        else
            m++
    }
    s := "  " SeciliGrup.ad " kısayolunda " m " mesaj" (a ? "  (+ " a " ayraç)" : "")
    if SeciliYol != ""
        s .= "     ·     📁 " SonParca(SeciliYol) ": " KlasordekiMesajSayisi(SeciliGrup, SeciliYol) " mesaj"
    SB.SetText(s)
}

; klasör satırlarını açık sarı boya (NM_CUSTOMDRAW)
ListeCizim(ctrl, lParam) {
    hdr := A_PtrSize * 3
    asama := NumGet(lParam, hdr, "UInt")
    if asama = 1                                  ; CDDS_PREPAINT
        return 0x20                               ; CDRF_NOTIFYITEMDRAW
    if asama = 0x10001 {                          ; CDDS_ITEMPREPAINT
        satir := NumGet(lParam, (A_PtrSize = 8) ? 56 : 36, "UPtr") + 1   ; dwItemSpec
        renkOfs := (A_PtrSize = 8) ? 80 : 48
        if satir <= Satirlar.Length {
            r := Satirlar[satir], arka := -1, yazi := 0x000000
            koyu := AktifTema().koyu
            if r.tur = "klasor" {
                ; klasör: açık temada açık sarı, koyu temada koyu altın zemin + sarı yazı (BGR)
                arka := koyu ? 0x24353B : 0xC8F3FF, yazi := koyu ? 0x7AD7F5 : 0x1E3A4A
            } else if r.g.ogeler[r.i].sep {
                ; ayraç: göze batmayan ince şerit
                arka := koyu ? 0x3A3230 : 0xE6E6E6, yazi := koyu ? 0xA0A0A0 : 0x707070
            } else if Renk(r.g.ogeler[r.i]) != ""
                arka := RenkBGR(r.g.ogeler[r.i].renk)         ; mesajın kendi rengi (yazı siyah)
            if arka >= 0 {
                NumPut("UInt", yazi, lParam, renkOfs)
                NumPut("UInt", arka, lParam, renkOfs + 4)
            }
        }
        return 0x2                                ; CDRF_NEWFONT
    }
    return 0
}

EditorTemizle(klasorMu := false) {
    global Yukleniyor := true, SeciliOge := ""
    edEtiket.Value := "", edMetin.Value := "", cbKlasor.Text := ""
    edEtiket.Enabled := false, edMetin.Enabled := false, ddTasi.Enabled := false, cbKlasor.Enabled := false
    Yukleniyor := false
}

SatirSecildi(ctrl, satir, secildi) {
    if secildi
        SatirYukle(satir)
    else if !ctrl.GetNext()
        EditorTemizle()
}

SatirCiftTik(ctrl, satir) {
    ; tıklanan satır: farenin altındaki satır (odaktaki satır başka olabilir)
    pt := Buffer(8, 0), ht := Buffer(24, 0)
    DllCall("GetCursorPos", "Ptr", pt)
    DllCall("ScreenToClient", "Ptr", lv.Hwnd, "Ptr", pt)
    NumPut("Int", Max(4, NumGet(pt, 0, "Int")), "Int", NumGet(pt, 4, "Int"), ht)
    altindaki := SendMessage(0x1012, 0, ht.Ptr, lv) + 1            ; LVM_HITTEST
    if altindaki >= 1
        satir := altindaki
    if satir < 1 || satir > Satirlar.Length
        return
    r := Satirlar[satir]
    if r.tur = "klasor"
        KlasoreGit(r.g, r.yol)
    else
        edMetin.Focus()
}

ListeSagTik(ctrl, satir, *) {
    if satir < 1 || satir > Satirlar.Length
        return
    r := Satirlar[satir]
    if r.tur = "klasor" {
        KlasorMenusu(r.g, r.yol)
        return
    }
    lv.Modify(0, "-Select")
    lv.Modify(satir, "Select Focus")
    SatirYukle(satir)
    o := r.g.ogeler[r.i]
    m := Menu()
    m.Add("Sil", (*) => OgeSil())
    if !o.sep {
        m.Add("✏  Düzenle", (*) => MesajDuzenle())
        m.Add()
        m.Add("🎨  Renk ver", RenkAltMenusu())
        m.Add("📋  Panoya kopyala", (*) => PanoyaKopyala())
    }
    m.Show()
}

; düzenle: mesaj metnine geç, imleci sona koy
MesajDuzenle() {
    if !IsObject(SeciliOge) || SeciliOge.sep
        return
    edMetin.Focus()
    n := StrLen(edMetin.Value)
    SendMessage(0xB1, n, n, edMetin)      ; EM_SETSEL
    SendMessage(0xB7, 0, 0, edMetin)      ; EM_SCROLLCARET
    SB.SetText("  Düzenleme: alttaki Mesaj metni kutusunda değiştir, Ctrl+S ile kaydet")
}

; ------------------------------------------------------------
;  RENK  (mesajın menüdeki renk kutusu + listedeki satır rengi)
; ------------------------------------------------------------
HazirRenkler() => [["Sarı", "FFF2A8"], ["Yeşil", "C6EFCE"], ["Mavi", "BDD7EE"], ["Kırmızı", "F4B6B6"]
                 , ["Turuncu", "FFD8A8"], ["Mor", "D9C3F0"], ["Pembe", "F8C8DC"], ["Gri", "D9D9D9"]]

RenkAltMenusu() {
    m := Menu()
    for r in HazirRenkler() {
        m.Add(r[1], RenkUygula.Bind(r[2]))
        try m.SetIcon(r[1], "HBITMAP:*" RenkKutusu(r[2]))
    }
    m.Add()
    m.Add("Özel renk seç...", (*) => OzelRenk())
    m.Add("Rengi kaldır", RenkUygula.Bind(""))
    return m
}

RenkMenusu() {
    if !IsObject(SeciliOge) || SeciliOge.sep {
        SB.SetText("  Önce listeden bir mesaj seç, sonra 🎨 Renk'e bas")
        return
    }
    RenkAltMenusu().Show()
}

RenkUygula(hex, *) {
    GeriAlKaydet()
    if !IsObject(SeciliOge) || SeciliOge.sep
        return
    SeciliOge.renk := hex
    o := SeciliOge
    KirliYap()
    ListeDoldur(o)
    SB.SetText(hex = "" ? "  Renk kaldırıldı" : "  Renk verildi — menüde mesajın yanında bu renkte kutu görünecek (Ctrl+S ile kaydet)")
}

; Windows'un renk seçme penceresi
OzelRenk() {
    static ozel := Buffer(64, 0xFF)
    cc := Buffer(A_PtrSize * 9, 0)
    NumPut("UInt", cc.Size, cc, 0)
    NumPut("Ptr", G.Hwnd, cc, A_PtrSize)
    bas := Renk(SeciliOge) != "" ? RenkBGR(SeciliOge.renk) : 0xA8F2FF
    NumPut("UInt", bas, cc, A_PtrSize * 3)
    NumPut("Ptr", ozel.Ptr, cc, A_PtrSize * 4)
    NumPut("UInt", 0x3, cc, A_PtrSize * 5)               ; CC_RGBINIT | CC_FULLOPEN
    if !DllCall("comdlg32\ChooseColorW", "Ptr", cc)
        return
    bgr := NumGet(cc, A_PtrSize * 3, "UInt")
    RenkUygula(Format("{:02X}{:02X}{:02X}", bgr & 0xFF, (bgr >> 8) & 0xFF, (bgr >> 16) & 0xFF))
}

; ------------------------------------------------------------
;  AYARLAR PENCERESİ  (üst çubuktaki ⚙ Ayarlar)
;  Yeni ayarlar buraya bölüm bölüm eklenecek
; ------------------------------------------------------------
; ---------- sekmeler (Mesajlar / Ayarlar) ----------
KontrolSeti() {
    m := Map()
    for hwnd, c in G
        m[hwnd] := true
    return m
}

YeniKontroller(onceki) {
    liste := []
    for hwnd, c in G
        if !onceki.Has(hwnd)
            liste.Push(c)
    return liste
}

SekmeSec(n) {
    global AktifSekme
    if n = 3 && !AdminSifreSor()
        return
    AktifSekme := n
    for c in MesajKontrol
        c.Visible := (n = 1)
    for c in AyarKontrol
        c.Visible := (n = 2) && AyarGorunur(c.Hwnd)   ; link bölümü açıkken diğer ayarlar gizlenir
    for c in AdminKontrol
        c.Visible := (n = 3) && AdminGorunur(c.Hwnd)        ; kapalı ayarlar / seçili olmayan sorgu gizli
    btnSekme3.Visible := true                       ; admin sekmesi her zaman görünür
    btnKilit.Visible := false
    SekmeRenkle()
    if n = 2 {
        AyarlariFormaYukle()
        if LinkPanelAcik
            LinkListesiDoldur()


    }
    else if n = 3 {
        UykuFormaYukle()
        UykuDurumYaz()
        AdminSorguSec(AdminSorgu)
        SB.SetText("  Admin paneli")
    } else
        DurumYaz()
    DllCall("RedrawWindow", "Ptr", G.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x485)   ; tam yeniden çiz
}

; ---------- 🔒 Admin şifresi ----------
AdminSifreSor() {
    global AdminAcik
    if AdminAcik
        return true
    ; ŞİMDİLİK ŞİFRESİZ: admin paneli şifre sormadan açılır.
    ; Şifreyi geri açmak için aşağıdaki 4 satırı silmen (ya da başına ; koyman) yeterli.
    if true {
        AdminAcik := true
        return true
    }
    sonuc := false, hak := 3
    sahip := (IsSet(G) && IsObject(G) && WinExist("ahk_id " G.Hwnd)) ? G : ""
    sg := Gui((sahip ? "+Owner" sahip.Hwnd " " : "") "-MinimizeBox +AlwaysOnTop", "Admin paneli")
    sg.SetFont("s10", "Segoe UI")
    serit := sg.Add("Text", "x0 y0 w6 h210")
    sg.SetFont("s24")
    ikon := sg.Add("Text", "x26 y20 w48 h48 Center", "🔒")
    sg.SetFont("s13 bold")
    TemaBaslik(sg.Add("Text", "x84 y20 w300", "Admin paneli"))
    sg.SetFont("s10 norm")
    TemaSoluk(sg.Add("Text", "x84 y+4 w300 cGray", "Devam etmek için yönetici şifresini gir."))
    ed := sg.Add("Edit", "x84 y+14 w300 h28 Password")
    sg.SetFont("s9 bold")
    hata := sg.Add("Text", "x84 y+6 w300 h18 cC62828", "")
    sg.SetFont("s10 norm")
    iptal := sg.Add("Button", "x164 y+12 w106 h32", "İptal")
    sg.SetFont("s10 bold")
    giris := sg.Add("Button", "x278 yp w106 h32 Default", "Giriş")
    sg.SetFont("s10 norm")

    Dene(*) {
        for sifre in ADMIN_SIFRELER
            if ed.Value == sifre {
                sonuc := true
                sg.Destroy()
                return
            }
        hak--
        if hak <= 0 {
            Log("UYARI", "Admin paneli: 3 kez yanlış şifre")
            sg.Destroy()
            return
        }
        hata.Value := "✖  Şifre yanlış  —  " hak " deneme hakkın kaldı"
        ed.Value := ""
        ed.Focus()
        SoundBeep(300, 80)
    }
    giris.OnEvent("Click", Dene)
    iptal.OnEvent("Click", (*) => sg.Destroy())
    sg.OnEvent("Close", (*) => sg.Destroy())
    sg.OnEvent("Escape", (*) => sg.Destroy())
    TemaUygula(sg)
    PencereSimgesi(sg)
    TemaAtla[hata.Hwnd] := true
    hata.SetFont("cC62828")
    serit.Opt("Background" AktifTema().vurgu)
    ikon.SetFont("c" AktifTema().vurgu)
    hwnd := sg.Hwnd
    if sahip
        sahip.Opt("+Disabled")
    EkrandaGoster(sg, "w408 h212")
    ed.Focus()
    WinWaitClose("ahk_id " hwnd)
    if sahip {
        sahip.Opt("-Disabled")
        WinActivate("ahk_id " sahip.Hwnd)
    }
    if sonuc {
        AdminAcik := true
        Log("BILGI", "Admin paneli açıldı")
    }
    return sonuc
}

AdminKilitle() {
    global AdminAcik := false
    SekmeSec(1)
    SB.SetText("  🔒 Admin paneli kilitlendi")
}

; tepsi menüsünden: Mesaj Yöneticisi'ni açıp Admin sekmesine geç (şifre sorar)
AdminAc() {
    YoneticiAc()
    SekmeSec(3)
}

; Mesaj Yöneticisi'ni açıp Ayarlar sekmesine geçer
AyarlarAc() {
    YoneticiAc()
    SekmeSec(2)
}

; Ayarlar sekmesinin kutuları (GuiOlustur içinde, sekme 2 seçiliyken çağrılır)
AyarSekmesiOlustur() {
    global AyarK := Map()
    gw := 520, y := 50

    Bolum(baslik, y, sx := 16) {
        G.SetFont("s10 bold")
        gb := G.Add("GroupBox", "x" sx " y" y " w" gw, baslik)
        G.SetFont("s10 norm")
        return gb
    }
    Bitir(gb, y0, y) => gb.Move(, , , y - y0 + 8)

    ; ================= SOL SÜTUN =================
    ; ---- ⌨ Yapıştırma ----
    y0 := 50, gb := Bolum("Yapıştırma", y0), y := y0 + 26
    G.Add("Text", "x32 y" y + 4, "Yöntem:")
    adlar := []
    for yy in YontemListesi()
        adlar.Push(yy[2])
    AyarK["Yontem"] := G.Add("DropDownList", "x110 y" y " w410", adlar)
    y += 34
    G.Add("Text", "x32 y" y + 4, "Yapıştırdıktan sonra bekleme (ms):")
    AyarK["Bekleme"] := G.Add("Edit", "x270 y" y " w70 Number")
    y += 32
    AyarK["PanoGeri"] := G.Add("CheckBox", "x32 y" y, "Yapıştırdıktan sonra eski panoyu geri yükle")
    y += 26
    AyarK["SonPano"] := G.Add("CheckBox", "x32 y" y " w488", "Son gönderilen mesaj panoda kalsın  (Ctrl+V ile başka üyeye de yapıştır)")
    y += 26
    AyarK["IsimKapali"] := G.Add("CheckBox", "x32 y" y, "Üye adı ve hitap kodlarını (%isim%, %hitap%) kullanma")
    AyarK["IsimKapali"].OnEvent("Click", (*) => IsimKoduAyari(AyarK["IsimKapali"].Value = 1))
    y += 22
    TemaSoluk(G.Add("Text", "x50 y" y " w470 cGray", "İşaretlenince mesajlarda %isim% → XX,  %hitap% → Bey olur. Kaldırınca geri gelir."))
    y += 24, Bitir(gb, y0, y)

    ; ---- 📋 Kısayol menüsü ----
    y0 := y + 14, gb := Bolum("Kısayol menüsü", y0), y := y0 + 26
    AyarK["KisayolKapali"] := G.Add("CheckBox", "x32 y" y, "Bütün kısayolları devre dışı bırak  (Win+A … çalışmaz)")
    AyarK["KisayolKapali"].OnEvent("Click", (*) => KisayollariKapat(AyarK["KisayolKapali"].Value = 1))
    y += 26
    ; ekranda hep üstte duran A B C … çubuğu + saydamlığı (aynı satırda)
    AyarK["Cubuk"] := G.Add("CheckBox", "x32 y" y + 2 " w200", "Kısayol çubuğunu göster")
    AyarK["Cubuk"].OnEvent("Click", (*) => CubukAcKapa(AyarK["Cubuk"].Value = 1))
    TemaSoluk(G.Add("Text", "x240 y" y + 4 " w70 cGray", "saydamlık:"))
    AyarK["CubukSaydam"] := G.Add("Slider", "x310 y" y " w210 h26 Range30-100 TickInterval10 ToolTip", 85)
    AyarK["CubukSaydam"].OnEvent("Change", (*) => CubukSaydamlik(AyarK["CubukSaydam"].Value))
    y += 32
    for a in AcKapaAyarlar() {
        if a[1] = "PanoGeri" || a[1] = "SonPano"    ; Yapıştırma bölümünde
            continue
        AyarK[a[1]] := G.Add("CheckBox", "x32 y" y, a[3])
        y += 26
    }
    G.Add("Text", "x32 y" y + 4, "Menüde görünen karakter sayısı:")
    AyarK["Onizleme"] := G.Add("Edit", "x270 y" y " w70 Number")
    y += 34
    G.Add("Text", "x32 y" y + 4, "Ayraç kalınlığı:")
    adlar := []
    for a in AyracKalinliklari()
        adlar.Push(a[1])
    AyarK["Ayrac"] := G.Add("DropDownList", "x270 y" y " w150", adlar)
    AyarK["Ayrac"].OnEvent("Change", (*) => AyracKalinlikSec(AyracKalinliklari()[AyarK["Ayrac"].Value][2]))
    ; önizleme: menüdeki çizginin aynısı
    AyarK["AyracOrnek"] := G.Add("Text", "x432 y" y + 12 " w88 h4 Background606060")
    AyarK["AyracOrta"] := y + 14
    TemaAtla[AyarK["AyracOrnek"].Hwnd] := true
    y += 30
    G.SetFont("s9 norm")
    TemaSoluk(G.Add("Text", "x32 y" y " w488 cGray", "Seçince hemen uygulanır. (Kısayol menüsü özel çizimle gösteriliyorsa geçerlidir.)"))
    G.SetFont("s10 norm")
    y += 24, Bitir(gb, y0, y)
    solAlt := y

    ; ================= SAĞ SÜTUN =================
    ; ---- 🚀 Başlangıç ----
    y0 := 50, gb := Bolum("Başlangıç", y0, 556), y := y0 + 26
    AyarK["Baslangic"] := G.Add("CheckBox", "x572 y" y, "Windows açılınca otomatik başlat")
    y += 26
    AyarK["Yonetici"] := G.Add("CheckBox", "x572 y" y, "Yönetici olarak çalıştır (yönetici pencerelerine yapıştırmak için)")
    y += 28, Bitir(gb, y0, y)

    ; ---- 🎨 Görünüm ----
    y0 := y + 14, gb := Bolum("Görünüm", y0, 556), y := y0 + 26
    G.Add("Text", "x572 y" y + 4, "Tema:")
    adlar := []
    for t in TemaListesi()
        adlar.Push(t.ad)
    AyarK["Tema"] := G.Add("DropDownList", "x650 y" y " w250", adlar)
    AyarK["Tema"].OnEvent("Change", (*) => TemaSec(AyarK["Tema"].Value))
    TemaSoluk(G.Add("Text", "x910 y" y + 4 " w150 cGray", "seçince hemen uygulanır"))
    y += 36, Bitir(gb, y0, y)

    ; ---- ⏱ LiveChat cevap sayacı ----
    y0 := y + 14, gb := Bolum("LiveChat cevap sayacı", y0, 556), y := y0 + 26
    G.Add("Text", "x572 y" y + 4, "İlk uyarı sesi:")
    AyarK["SayacKirmizi"] := G.Add("DropDownList", "x690 y" y " w90", SayacSureAdlari())
    TemaSoluk(G.Add("Text", "x792 y" y + 4 " w270 cGray", "uzantıda simgesinden ayarlanır"))
    AyarK["SayacKirmizi"].OnEvent("Change", (*) => SayacAyarSec())
    y += 36
    G.Add("Text", "x572 y" y + 4, "Uyarı sesi:")
    adlar := []
    for t in SayacSesTonlari()
        adlar.Push(t[2])
    AyarK["SayacTon"] := G.Add("DropDownList", "x690 y" y " w170", adlar)
    AyarK["SayacTon"].OnEvent("Change", (*) => (SayacAyarSec(), SayacSesDene()))
    G.Add("Text", "x872 y" y + 4, "Ses:")
    AyarK["SayacSeviye"] := G.Add("Slider", "x904 y" y " w96 h28 Range5-100 TickInterval25 ToolTip", 40)
    AyarK["SayacSeviye"].OnEvent("Change", (*) => SayacAyarSec())
    b := G.Add("Button", "x1002 y" y - 1 " w62 h28", "▶ Dene")
    b.OnEvent("Click", (*) => SayacSesDene())
    y += 38
    G.SetFont("s10 bold")
    b := G.Add("Button", "x572 y" y " w220 h32", "⏱  Sayacı başlat")
    G.SetFont("s10 norm")
    b.OnEvent("Click", LiveChatSayacBaslat)
    y += 42, Bitir(gb, y0, y)

    ; ---- butonlar ----
    y += 16
    G.SetFont("s10 bold")
    b1 := G.Add("Button", "x556 y" y " w170 h32", "Ayarları kaydet")
    G.SetFont("s10 norm")
    b2 := G.Add("Button", "x+10 w130 h32", "Geri al")
    b3 := G.Add("Button", "x+10 w170 h32", "Mesajlara dön")
    b1.OnEvent("Click", (*) => AyarlarKaydet())
    b2.OnEvent("Click", (*) => (AyarlariFormaYukle(), SB.SetText("  Kaydedilmemiş ayar değişiklikleri geri alındı")))
    b3.OnEvent("Click", (*) => SekmeSec(1))

    ; ---- 🔗 link / mail güncelleme: kapalı gelir, düğmeyle açılır ----
    y := Max(y + 32, solAlt + 8) + 16
    global LinkBtn := G.Add("Button", "x16 y" y " w1120 h32 Left", "")
    LinkBtn.OnEvent("Click", (*) => LinkPanelAcKapa())
    oncekiler := KontrolSeti()
    LinkBolumuOlustur(y + 42)
    for c in YeniKontroller(oncekiler)
        LinkHwnd[c.Hwnd] := true
    LinkPanelAcKapa(false)
}

; ---------- 🔒 Admin paneli (şifreyle açılır) ----------
AdminSekmesiOlustur() {
    ; ---- düzen ölçüleri (sol sütun) ----
    ; etiket: x32 (w104)  |  kutu: x140 (w240)  |  düğme: x390 (w130)
    LX := 32, KX := 140, KW := 240, BX := 390, BW := 130, SATIR := 36
    y := 50

    ; ---- üst bilgi ----
    G.SetFont("s12 bold")
    TemaBaslik(G.Add("Text", "x16 y" y + 4 " w300", "Admin paneli"))
    G.SetFont("s9 norm cGray")
    TemaSoluk(G.Add("Text", "x320 y" y + 9 " w500", "Uyku modu, erişim engeli ve Güvenli İnternet sorgusu"))
    G.SetFont("s10 norm cDefault")
    b := AdminSag["kilit"] := G.Add("Button", "x996 y" y " w140 h30", "🔒 Kilitle")
    b.OnEvent("Click", (*) => AdminKilitle())
    y += 44

    ; küçük bölüm başlığı + altında ince çizgi
    AltBaslik(yazi, y, aciklama := "") {
        G.SetFont("s10 bold c1565C0")
        TemaBaslik(G.Add("Text", "x32 y" y " w" (aciklama != "" ? 200 : 488), yazi))
        if aciklama != "" {
            G.SetFont("s9 norm cGray")
            TemaSoluk(G.Add("Text", "x232 y" y + 2 " w288 Right", aciklama))
        }
        G.SetFont("s10 norm cDefault")
        TemaCizgi(G.Add("Text", "x32 y" y + 23 " w488 h1"))      ; temaya uygun ince çizgi
    }
    Etiket(yazi, y) => G.Add("Text", "x" LX " y" y + 4 " w104", yazi)

    ; ================= SOL SÜTUN: 😴 Uyku modu =================
    y0 := y
    G.SetFont("s10 bold")
    gb := G.Add("GroupBox", "x16 y" y0 " w520", "Uyku modu  —  gece vardiyası alarmı")
    G.SetFont("s10 norm")
    y += 30

    ; -- durum + büyük düğme --
    G.SetFont("s16 bold")
    AyarK["UykuDurum"] := G.Add("Text", "x" LX " y" y + 4 " w230 h32", "○ KAPALI")
    G.SetFont("s11 bold")
    AyarK["UykuBtn"] := G.Add("Button", "x270 y" y " w250 h40", "▶  Uyku modunu başlat")
    G.SetFont("s10 norm")
    AyarK["UykuBtn"].OnEvent("Click", (*) => UykuDegistir())
    y += 46
    G.SetFont("s10 bold")
    AyarK["UykuAlt"] := G.Add("Text", "x" LX " y" y " w488 h22", "")
    G.SetFont("s10 norm")
    y += 30
    ; -- ne izlensin: LiveChat (yeni sohbet), PayPanel (ekrandan, OCR: "yatırım" / "çekim" yazısı) ya da ikisi --
    Etiket("Ne izlensin:", y)
    AyarK["U_Izle"] := G.Add("DropDownList", "x" KX " y" y " w" 520 - KX, UykuIzleSecenekleri())
    AyarK["U_Izle"].OnEvent("Change", UykuIzleSec)
    y += 38

    ; -- araç sırası: [⚙ Ayarlar (aç/kapa)]  [Kontrol et]  [Nasıl çalışır?] --
    global UykuAyarBtn := G.Add("Button", "x" LX " y" y " w236 h30 Left", "")
    UykuAyarBtn.OnEvent("Click", (*) => UykuAyarlariAcKapa())
    b := G.Add("Button", "x" LX + 244 " y" y " w118 h30", "Kontrol et")
    b.OnEvent("Click", (*) => UykuGereksinimKontrol())
    b := G.Add("Button", "x" LX + 370 " y" y " w118 h30", "Nasıl çalışır?")
    b.OnEvent("Click", (*) => UykuYardim())
    y += 42
    kapaliBoy := y - y0 - 2
    oncekiler := KontrolSeti()

    ; -- okuma ve alarm (hepsi tek bölümde) --
    AltBaslik("Okuma ve alarm", y)
    y += 28
    ; "Nasıl okusun" LiveChat içindir: sadece PayPanel izlenirken gizlenir, altındakiler yukarı kayar
    yontemOnce := KontrolSeti()
    Etiket("Nasıl okusun:", y)
    AyarK["U_Yontem"] := G.Add("DropDownList", "x" KX " y" y " w" KW, ["Sayfadan oku (ekran okumadan)", "Ekran okuma (OCR)"])
    AyarK["U_Yontem"].OnEvent("Change", UykuYontemSec)
    b := G.Add("Button", "x" BX " y" y - 1 " w" BW " h28", "Sayfayı test et")
    b.OnEvent("Click", SohbetTesti)
    y += SATIR
    global UykuLcHwnd := Map(), UykuLcBoy := SATIR
    for c in YeniKontroller(yontemOnce)
        UykuLcHwnd[c.Hwnd] := true
    ortaOnce := KontrolSeti()
    Etiket("Okuma aralığı:", y)
    AyarK["U_Aralik"] := G.Add("Edit", "x" KX " y" y " w52 h26 Number Center")
    AyarK["U_Aralik"].OnEvent("Change", (*) => SetTimer(UykuAyarKaydet, -700))
    G.Add("Text", "x" KX + 60 " y" y + 4, "saniyede bir")
    b := G.Add("Button", "x" BX " y" y - 1 " w" BW " h28", "Şimdi oku")
    b.OnEvent("Click", (*) => UykuOku())
    y += SATIR
    Etiket("Alarm sesi:", y)
    adlar := []
    for a in AlarmSesleri()
        adlar.Push(a[1])
    AyarK["U_Ses"] := G.Add("DropDownList", "x" KX " y" y " w" KW, adlar)
    AyarK["U_Ses"].OnEvent("Change", (*) => UykuAyarKaydet())
    b := G.Add("Button", "x" BX " y" y - 1 " w61 h28", "▶ Dene")
    b.OnEvent("Click", (*) => AlarmSesiDene())
    b := G.Add("Button", "x" BX + 69 " y" y - 1 " w61 h28", "■ Dur")
    b.OnEvent("Click", (*) => SesDurdur())
    y += SATIR
    Etiket("Bilgisayar sesi:", y)
    adlar := []
    for sv in SesSeviyeleri()
        adlar.Push(sv[1])
    AyarK["U_Seviye"] := G.Add("DropDownList", "x" KX " y" y " w" KW, adlar)
    AyarK["U_Seviye"].OnEvent("Change", (*) => UykuAyarKaydet())
    y += SATIR

    ; -- okunacak alan: SADECE "Ekran okuma (OCR)" seçiliyken görünür --
    global UykuOrtaKontrol := []
    for c in YeniKontroller(ortaOnce) {
        c.GetPos(, &cy)
        UykuOrtaKontrol.Push([c, cy])
    }
    ocrBas := y, ocrOnce := KontrolSeti()
    AltBaslik("Okunacak alan", y, "ekran okuma (OCR) için")
    y += 28
    etiketler := ["Sol", "Üst", "Sağ", "Alt"], xs := [LX, 120, 208, 296]
    for i, k in ["x1", "y1", "x2", "y2"] {
        G.Add("Text", "x" xs[i] " y" y + 4 " w28", etiketler[i])
        AyarK["U_" k] := G.Add("Edit", "x" xs[i] + 30 " y" y " w52 h26 Number Center")
        AyarK["U_" k].OnEvent("Change", (*) => SetTimer(UykuAyarKaydet, -700))
    }
    b := G.Add("Button", "x" BX " y" y - 1 " w" BW " h28", "Ekrandan seç")
    b.OnEvent("Click", (*) => UykuAlanSec())
    y += SATIR
    global UykuOcrHwnd := Map(), UykuOcrBoy := y - ocrBas
    for c in YeniKontroller(ocrOnce)
        UykuOcrHwnd[c.Hwnd] := true
    altOnce := KontrolSeti()                     ; buradan sonrakiler OCR alanı gizlenince yukarı kayar

    ; -- PayPanel alanı: SADECE «Ne izlensin»de PayPanel seçiliyken görünür --
    payBas := y, payOnce := KontrolSeti()
    AltBaslik("PayPanel alanı", y, "yatırım / çekim talebi")
    y += 28
    etiketler := ["Sol", "Üst", "Sağ", "Alt"], xs := [LX, 120, 208, 296]
    for i, k in ["px1", "py1", "px2", "py2"] {
        G.Add("Text", "x" xs[i] " y" y + 4 " w28", etiketler[i])
        AyarK["U_" k] := G.Add("Edit", "x" xs[i] + 30 " y" y " w52 h26 Number Center")
        AyarK["U_" k].OnEvent("Change", (*) => SetTimer(UykuAyarKaydet, -700))
    }
    b := G.Add("Button", "x" BX " y" y - 1 " w" BW " h28", "Ekrandan seç")
    b.OnEvent("Click", (*) => UykuPayAlanSec())
    y += SATIR
    global UykuPayHwnd := Map(), UykuPayBoy := y - payBas
    for c in YeniKontroller(payOnce)
        UykuPayHwnd[c.Hwnd] := true
    payAltOnce := KontrolSeti()                  ; buradan sonrakiler PayPanel alanı gizliyken yukarı kayar

    ; -- telefona bildir (ntfy) --
    AltBaslik("Telefona bildir", y, "ntfy uygulaması")
    y += 28
    AyarK["U_NtfyAktif"] := G.Add("CheckBox", "x" LX " y" y + 3 " w340", "Alarm çalınca telefona da bildirim gönder")
    AyarK["U_NtfyAktif"].OnEvent("Click", (*) => (UykuAyarKaydet(), UykuOcrDuzenle()
        , DllCall("RedrawWindow", "Ptr", G.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x485)
        , SB.SetText(AyarK["U_NtfyAktif"].Value ? "  📱 Telefon bildirimi AÇIK" : "  📵 Telefon bildirimi KAPALI")))
    b := G.Add("Button", "x" BX " y" y - 1 " w" BW " h28", "Nasıl çalışır?")
    b.OnEvent("Click", (*) => NtfyYardim())
    y += SATIR
    ; -- konu adı / test / durum: SADECE "telefona bildirim gönder" işaretliyken görünür --
    ntfyBas := y, ntfyOnce := KontrolSeti()
    Etiket("Konu adı:", y)
    AyarK["U_Ntfy"] := G.Add("ComboBox", "x" KX " y" y " w" KW)      ; listeden seç ya da yeni ad yaz
    AyarK["U_Ntfy"].OnEvent("Change", (*) => SetTimer(UykuAyarKaydet, -700))
    b := G.Add("Button", "x" BX " y" y - 1 " w" BW " h28", "Test gönder")
    b.OnEvent("Click", (*) => (UykuAyarKaydet(), BildirimTesti()))
    y += 32
    G.SetFont("s9 norm")
    AyarK["U_NtfyDurum"] := G.Add("Text", "x" KX " y" y " w380 cGray", "Kendi konunu seç ya da yeni ad yaz.")
    G.SetFont("s10 norm")
    y += 26
    global UykuNtfyHwnd := Map(), UykuNtfyBoy := y - ntfyBas
    for c in YeniKontroller(ntfyOnce)
        UykuNtfyHwnd[c.Hwnd] := true
    sonOnce := KontrolSeti()                     ; "Son okuma": bildirim ayarları gizliyken o kadar yukarı kayar

    ; -- 🖼 son okuma --
    AltBaslik("Son okuma", y)
    y += 28
    G.SetFont("s10 bold")
    AyarK["U_Sonuc"] := G.Add("Text", "x" LX " y" y " w378 h22", "Henüz okuma yapılmadı")
    G.SetFont("s9 norm cGray")
    AyarK["U_Zaman"] := G.Add("Text", "x" LX + 380 " y" y + 2 " w108 Right", "")     ; saat: aynı satırın sağında
    G.SetFont("s10 bold")
    AyarK["U_PaySonuc"] := G.Add("Text", "x" LX " y" y + 24 " w488 h22", "")      ; PayPanel'in son okuması
    G.SetFont("s9 norm cDefault")
    AyarK["U_Metin"] := G.Add("Text", "x" LX " y" y + 48 " w488 h18", "")
    G.SetFont("s10 norm cDefault")
    y += 70
    ; [kontrol, ilk y, son okumada mı]: OCR alanı gizliyken hepsi UykuOcrBoy kadar,
    ; bildirim ayarları gizliyken "Son okuma" ayrıca UykuNtfyBoy kadar yukarı kayar
    global UykuAltKontrol := []
    for c in YeniKontroller(altOnce) {
        c.GetPos(, &cy)
        UykuAltKontrol.Push([c, cy, !sonOnce.Has(c.Hwnd), !payAltOnce.Has(c.Hwnd)])
    }
    global UykuGb := gb, UykuGbBoy := [kapaliBoy, y - y0 + 6]
    for c in YeniKontroller(oncekiler)
        UykuAyarHwnd[c.Hwnd] := true
    UykuAyarlariAcKapa(false)
    alt := y + 6                                        ; iki sütunun ortak alt kenarı
    global AdminSolAlt := alt
    ; sağ sütun: iki sorgu, üstte sekme gibi seçilir (BTK | Güvenli İnternet)
    G.SetFont("s10 bold")
    global AdminSorguSekme := [G.Add("Text", "x556 y" y0 " w200 h30 Center 0x200", "Erişim engeli (TİB)")
                             , G.Add("Text", "x+4 yp w200 h30 Center 0x200", "Güvenli İnternet")]
    G.SetFont("s10 norm")
    for i, c in AdminSorguSekme {
        c.OnEvent("Click", AdminSorguSec.Bind(i))
        TemaAtla[c.Hwnd] := true
    }
    oncekiler := KontrolSeti()
    BtkBolumOlustur(y0 + 38)
    for c in YeniKontroller(oncekiler)
        BtkHwnd[c.Hwnd] := true
    oncekiler := KontrolSeti()
    GuvBolumOlustur(y0 + 38)
    for c in YeniKontroller(oncekiler)
        GuvHwnd[c.Hwnd] := true

}



; ---------- Ayarlar › 🔗 Link ve mail adreslerini güncelle (tıklayınca açılır) ----------
LinkBolumuOlustur(y0) {
    ; konum/boyutlar AdminYerlestir'de ayarlanır (pencere büyüyünce bölüm de büyür)
    global AdminSagUst := y0, LinkUstNormal := y0, LinkBtnY := y0 - 42
    S := AdminSag
    G.SetFont("s10 bold")
    S["kutu"] := G.Add("GroupBox", "x556 y" y0 " w580 h400", "Mesajlardaki linkler ve mail adresleri")
    G.SetFont("s9 norm")
    S["bilgi"] := AyarK["L_Bilgi"] := TemaSoluk(G.Add("Text", "x880 y" y0 + 32 " w240 cGray", ""))
    ; linkler / mail adresleri: iki ayrı görünüm (sekme gibi)
    G.SetFont("s10 bold")
    S["fLink"] := G.Add("Text", "x572 y" y0 + 26 " w150 h28 Center 0x200", "Linkler")
    S["fMail"] := G.Add("Text", "x+4 yp w150 h28 Center 0x200", "Mail adresleri")
    S["fLink"].OnEvent("Click", (*) => LinkFiltreSec("Link"))
    S["fMail"].OnEvent("Click", (*) => LinkFiltreSec("Mail"))
    TemaAtla[S["fLink"].Hwnd] := true, TemaAtla[S["fMail"].Hwnd] := true
    G.SetFont("s10 norm")
    S["liste"] := AyarK["L_Liste"] := G.Add("ListView", "x572 y" y0 + 62 " w548 h200 -Multi Grid +LV0x10000", ["Kısayol", "Klasör", "Link"])
    AyarK["L_Liste"].OnEvent("DoubleClick", (*) => LinkMesajaGit())
    AyarK["L_Liste"].OnEvent("ContextMenu", (*) => LinkSagTik())
    AyarK["L_Liste"].OnEvent("ItemSelect", (ctrl, row, sec) => (sec && row <= LinkSatirlar.Length ? (AyarK["L_Eski"].Value := LinkSatirlar[row].url) : 0))

    ; -- linki toplu değiştir --
    G.SetFont("s10 bold c1565C0")
    S["baslik"] := TemaBaslik(G.Add("Text", "x572 y300 w548", "🔁  Linki / maili her yerde değiştir"))
    G.SetFont("s10 norm cDefault")
    S["cizgi"] := TemaCizgi(G.Add("Text", "x572 y321 w548 h1"))
    S["eskiT"] := G.Add("Text", "x572 y340 w76", "Eski:")
    S["eski"] := AyarK["L_Eski"] := G.Add("Edit", "x652 y340 w468 h26")
    S["yeniT"] := G.Add("Text", "x572 y374 w76", "Yeni:")
    S["yeni"] := AyarK["L_Yeni"] := G.Add("Edit", "x652 y374 w468 h26")
    b := S["yenile"] := G.Add("Button", "x572 y410 w110 h32", "↻ Yenile")
    b.OnEvent("Click", (*) => LinkListesiDoldur())
    b := S["git"] := G.Add("Button", "x690 y410 w170 h32", "Mesaja git / düzenle")
    b.OnEvent("Click", (*) => LinkMesajaGit())
    G.SetFont("s10 bold")
    b := S["degistir"] := G.Add("Button", "x950 y410 w170 h32", "✔ Tümünü değiştir")
    G.SetFont("s10 norm")
    b.OnEvent("Click", (*) => LinkTopluDegistir())

}

; Ayarlar sekmesi: link bölümü açıkken üstteki ayarlar gizlenir, bölüm sekmenin tamamını kullanır
AyarGorunur(h) {
    if LinkHwnd.Has(h)
        return LinkPanelAcik
    if h = LinkBtn.Hwnd
        return true
    return !LinkPanelAcik
}

LinkPanelAcKapa(acik?) {
    global LinkPanelAcik, AktifSekme, AdminSagUst
    LinkPanelAcik := IsSet(acik) ? acik : !LinkPanelAcik
    sekmede := IsSet(AktifSekme) && AktifSekme = 2
    ; açıkken düğme en üste çıkar, bölüm altında pencerenin sonuna kadar uzanır
    LinkBtn.Move(, LinkPanelAcik ? 50 : LinkBtnY)
    AdminSagUst := LinkPanelAcik ? 92 : LinkUstNormal
    if IsSet(AyarKontrol)                      ; ilk kurulumda liste henüz yok
        for c in AyarKontrol
            try c.Visible := sekmede && AyarGorunur(c.Hwnd)
    LinkBtn.Text := LinkPanelAcik ? "   ▾   Link ve mail adreslerini güncelle  (kapat, ayarlara dön)" : "   ▸   Link ve mail adreslerini güncelle"
    try {
        G.GetClientPos(, , &cw, &ch)
        if cw
            AdminYerlestir(cw, ch)
    }
    if LinkPanelAcik && sekmede
        LinkListesiDoldur()
    DllCall("RedrawWindow", "Ptr", G.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x485)
}

; kayıtlı ayarları kutulara doldurur
AyarlariFormaYukle() {
    for a in AcKapaAyarlar()
        AyarK[a[1]].Value := AYAR.%a[1]% ? 1 : 0
    AyarK["Onizleme"].Value := AYAR.Onizleme
    AyarK["Bekleme"].Value := AYAR.Bekleme
    for i, yy in YontemListesi()
        if yy[1] = AYAR.Yontem
            AyarK["Yontem"].Choose(i)
    AyarK["Baslangic"].Value := FileExist(BaslangicKisayolu()) != "" ? 1 : 0
    AyarK["Yonetici"].Value := AYAR.Yonetici ? 1 : 0
    for i, t in TemaListesi()
        if t.ad = AYAR.Tema
            AyarK["Tema"].Choose(i)
    AyarK["Cubuk"].Value := AYAR.Cubuk ? 1 : 0
    AyarK["KisayolKapali"].Value := AYAR.KisayolKapali ? 1 : 0
    AyarK["SayacKirmizi"].Choose(SayacSureSira(AYAR.SayacKirmizi))
    AyarK["SayacTon"].Choose(SayacTonSira(AYAR.SayacTon))
    AyarK["SayacSeviye"].Value := AYAR.SayacSeviye
    AyarK["IsimKapali"].Value := AYAR.UyeAdi ? 0 : 1
    for i, a in AyracKalinliklari()
        if a[2] = AYAR.AyracKalin
            AyarK["Ayrac"].Choose(i)
    AyracOrnekGuncelle()
    AyarK["CubukSaydam"].Value := AYAR.CubukSaydam
    SB.SetText("  Ayarlar  —  değiştirip '✔ Ayarları kaydet'e bas")
}

AyarlarKaydet() {
    k := AyarK
    for a in AcKapaAyarlar() {
        v := k[a[1]].Value = 1
        AYAR.%a[1]% := v
        AyarYaz(a[2], v ? 1 : 0)
    }

    if IsNumber(k["Onizleme"].Value) {
        AYAR.Onizleme := Max(20, Integer(k["Onizleme"].Value))
        AyarYaz("OnizlemeUzunluk", AYAR.Onizleme)
    }
    if IsNumber(k["Bekleme"].Value) {
        AYAR.Bekleme := Integer(k["Bekleme"].Value)
        AyarYaz("BeklemeMs", AYAR.Bekleme)
    }
    if k["Yontem"].Value {
        AYAR.Yontem := YontemListesi()[k["Yontem"].Value][1]
        AyarYaz("YapistirmaYontemi", AYAR.Yontem)
    }
    if (k["Baslangic"].Value = 1) != (FileExist(BaslangicKisayolu()) != "")
        BaslangicDegistir()
    yon := k["Yonetici"].Value = 1, degisti := (yon != AYAR.Yonetici)
    AYAR.Yonetici := yon
    AyarYaz("YoneticiModu", yon ? 1 : 0)
    AyarMenuGuncelle()
    Log("BILGI", "Ayarlar kaydedildi")
    SB.SetText("  ✔ Ayarlar kaydedildi  " FormatTime(, "HH:mm:ss"))
    if degisti && MsgBox("Yönetici modu değişti. Program şimdi yeniden başlatılsın mı?", "Ayarlar", "YesNo Iconi") = "Yes"
        Reload()
}



KlasorListesiDoldur(g) {
    cbKlasor.Delete()
    cbKlasor.Add(["(klasör yok)"])
    cbKlasor.Add(Klasorler(g))
}

SatirYukle(satir) {
    global Yukleniyor, SeciliOge
    if satir < 1 || satir > Satirlar.Length
        return
    r := Satirlar[satir]
    if r.tur = "klasor" {
        EditorTemizle()
        SB.SetText("  📁 " SonParca(r.yol) ": " KlasordekiMesajSayisi(r.g, r.yol) " mesaj  —  çift tıkla: aç   ·   sağ tık: yeniden adlandır / kaldır")
        return
    }
    o := r.g.ogeler[r.i], ya := YolAyir(o)
    Yukleniyor := true
    SeciliOge := o
    edEtiket.Value := ya[2]
    edMetin.Value := StrReplace(o.metin, "`n", "`r`n")
    KlasorListesiDoldur(r.g)
    cbKlasor.Text := ya[1] = "" ? "(klasör yok)" : ya[1]
    for i, g in Gruplar
        if Ayni(g, r.g)
            ddTasi.Choose(i)
    edEtiket.Enabled := !o.sep, edMetin.Enabled := !o.sep, ddTasi.Enabled := true, cbKlasor.Enabled := true
    Yukleniyor := false
}

AlanDegisti() {
    global SonYazma, SonYazilan
    if Yukleniyor || !IsObject(SeciliOge) || SeciliOge.sep
        return
    ; yazarken her 1,5 sn'lik duraklamada bir geri alma noktası
    if !Ayni(SonYazilan, SeciliOge) || A_TickCount - SonYazma > 1500
        GeriAlKaydet()
    SonYazilan := SeciliOge, SonYazma := A_TickCount
    SeciliOge.etiket := EtiketKur(OgeYolu(SeciliOge), Trim(edEtiket.Value))
    SeciliOge.metin := RTrim(StrReplace(edMetin.Value, "`r", ""), " `t`n")
    if row := lv.GetNext()
        lv.Modify(row, "Col4", Trim(edEtiket.Value), Onizleme(SeciliOge.metin))
    KirliYap()
}

; Klasör kutusu: yazılan/seçilen klasöre taşı
KlasorAlaniUygula() {
    GeriAlKaydet()
    if Yukleniyor || !IsObject(SeciliOge)
        return
    yeni := Trim(cbKlasor.Text)
    yeni := (yeni = "(klasör yok)") ? "" : YolTemizle(yeni)
    ya := YolAyir(SeciliOge)
    if yeni == ya[1]
        return
    SeciliOge.etiket := EtiketKur(yeni, ya[2], SeciliOge.sep)
    o := SeciliOge
    KirliYap()
    Yenile()
    SB.SetText("  Taşındı  →  " (yeni = "" ? "klasörsüz (en üst)" : "📁 " yeni))
}

SeciliSatir() {
    row := lv.GetNext()
    return (row && row <= Satirlar.Length) ? Satirlar[row] : ""
}

; satırın kapsadığı öğe sıraları (klasörse içindeki hepsi)
; ------------------------------------------------------------
;  Fareyle sürükle-bırak: listede bir mesajı (ya da klasörü) tutup
;   - başka bir mesajın üstüne bırak  -> o sıraya taşınır
;   - bir 📁 klasörün üstüne bırak    -> klasörün içine taşınır
; ------------------------------------------------------------
ListeSurukle(ctrl, lParam) {
    if Trim(edAra.Value) != "" {
        SB.SetText("  Sürükleyerek sıralamak için önce aramayı temizle")
        return
    }
    kaynak := NumGet(lParam, A_PtrSize * 3, "Int") + 1          ; NMLISTVIEW.iItem
    if kaynak < 1 || kaynak > Satirlar.Length
        return
    r := Satirlar[kaynak], t := AktifTema()
    ; sürüklenen şeyin adı
    if r.tur = "klasor"
        yazi := "📁  " SonParca(r.yol)
    else {
        o := r.g.ogeler[r.i], ya := YolAyir(o)
        yazi := o.sep ? "━━  ayraç  ━━" : "✉  " (ya[2] != "" ? ya[2] : Onizleme(o.metin))
    }
    if StrLen(yazi) > 48
        yazi := SubStr(yazi, 1, 46) "…"

    ; 1) fareyi takip eden "hayalet" etiket (tıklamayı engellemez, odak çalmaz)
    hayalet := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000020 +Owner" G.Hwnd)
    hayalet.BackColor := t.vurgu
    hayalet.MarginX := 12, hayalet.MarginY := 6
    hayalet.SetFont("s10 bold cFFFFFF", "Segoe UI")
    hy := hayalet.Add("Text", "BackgroundTrans", yazi)
    hayalet.SetFont("s9 norm cFFFFFF")
    hBilgi := hayalet.Add("Text", "y+2 BackgroundTrans w260", "Bırakacağın yeri seç…")
    ; 2) bırakılacak yeri gösteren kalın çizgi
    cizgi := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000020 +Owner" G.Hwnd)
    cizgi.BackColor := t.vurgu
    lv.GetPos(, , &lw, &lh)
    ; kaynak satırı soluk göster (LVIS_CUT)
    SatirDurum(kaynak, 0x4, true)

    hedef := 0, onceki := -1, x := 0, y := 0
    ht := Buffer(24, 0), pt := Buffer(8, 0), rc := Buffer(16, 0)
    ilk := true
    while GetKeyState("LButton", "P") {
        DllCall("GetCursorPos", "Ptr", pt)
        mx := NumGet(pt, 0, "Int"), my := NumGet(pt, 4, "Int")
        if ilk {
            hayalet.Show("NoActivate x" mx + 18 " y" my + 14 " AutoSize")
            WinSetTransparent(235, hayalet)
            try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hayalet.Hwnd, "Int", 33, "Int*", 2, "Int", 4)   ; yuvarlak köşe
            ilk := false
        } else
            hayalet.Move(mx + 18, my + 14)
        DllCall("ScreenToClient", "Ptr", lv.Hwnd, "Ptr", pt)
        x := NumGet(pt, 0, "Int"), y := NumGet(pt, 4, "Int")
        if y < 28                                                ; kenarlara gelince listeyi kaydır
            SendMessage(0x1014, 0, -20, lv)                      ; LVM_SCROLL
        else if y > lh - 12
            SendMessage(0x1014, 0, 20, lv)
        NumPut("Int", Max(4, x), ht, 0), NumPut("Int", y, ht, 4)
        hedef := SendMessage(0x1012, 0, ht.Ptr, lv) + 1           ; LVM_HITTEST
        if hedef != onceki {
            SatirVurgu(0)
            k := hedef ? Satirlar[hedef] : ""
            if !hedef || hedef = kaynak {
                cizgi.Hide()
                hBilgi.Value := hedef = kaynak ? "Bırakacağın yeri seç…" : "Liste dışında — bırakırsan iptal"
            } else if k.tur = "klasor" {
                cizgi.Hide()
                SatirVurgu(hedef, true)
                hBilgi.Value := "📂  " SonParca(k.yol) " klasörünün İÇİNE"
            } else {
                ; çizgi: yukarı taşırken satırın üstüne, aşağı taşırken altına
                NumPut("Int", 0, rc, 0)                           ; LVIR_BOUNDS
                SendMessage(0x100E, hedef - 1, rc.Ptr, lv)        ; LVM_GETITEMRECT
                cy := hedef < kaynak ? NumGet(rc, 4, "Int") - 2 : NumGet(rc, 12, "Int") - 2
                p := Buffer(8, 0), NumPut("Int", 0, p, 0), NumPut("Int", cy, p, 4)
                DllCall("ClientToScreen", "Ptr", lv.Hwnd, "Ptr", p)
                cizgi.Show("NoActivate x" NumGet(p, 0, "Int") " y" NumGet(p, 4, "Int") " w" lw - 22 " h4")
                hBilgi.Value := (hedef < kaynak ? "▲  " : "▼  ") hedef ". satırın " (hedef < kaynak ? "üstüne" : "altına")
            }
            onceki := hedef
        }
        Sleep(15)
    }
    hayalet.Destroy(), cizgi.Destroy()
    SatirVurgu(0)
    SatirDurum(kaynak, 0x4, false)
    if !hedef || hedef = kaynak
        return
    SatirTasi(kaynak, hedef)
}

; satıra durum bayrağı koy / kaldır (0x4 = LVIS_CUT soluk, 0x8 = LVIS_DROPHILITED vurgulu)
SatirDurum(satir, bayrak, acik) {
    li := Buffer(88, 0)
    NumPut("UInt", acik ? bayrak : 0, li, 12), NumPut("UInt", bayrak, li, 16)
    SendMessage(0x102B, satir ? satir - 1 : -1, li.Ptr, lv)     ; LVM_SETITEMSTATE
}

; satırı "bırakılacak yer" olarak vurgula (LVIS_DROPHILITED); satir=0 -> hepsinden kaldır
SatirVurgu(satir, acik := false) => SatirDurum(satir, 0x8, acik)

SatirTasi(kaynak, hedef) {
    r := Satirlar[kaynak], k := Satirlar[hedef], g := r.g
    if !Ayni(g, k.g)
        return
    ; klasör kendi içine (ya da alt klasörüne) taşınamaz
    if r.tur = "klasor" && k.tur = "klasor" && YolIcinde(k.yol, r.yol)
        return
    GeriAlKaydet()
    blok := SatirBlogu(r)
    tasinan := []
    for i in blok
        tasinan.Push(g.ogeler[i])
    if k.tur = "klasor" {
        ; klasörün içine: yolu değiştir, klasördeki son mesajın arkasına koy
        if r.tur = "klasor"
            KlasorYolDegistir(g, r.yol, k.yol "/" SonParca(r.yol))
        else {
            o := tasinan[1], ya := YolAyir(o)
            o.etiket := EtiketKur(k.yol, ya[2], o.sep)
        }
        kblok := SatirBlogu(k)
        capa := g.ogeler[kblok[kblok.Length]]
        yon := 1
    } else {
        capa := g.ogeler[k.i]
        yon := hedef < kaynak ? -1 : 1
    }
    if ObjHasValue(tasinan, capa) {                            ; kendi üstüne bırakıldı
        KirliYap(), ListeDoldur(r.tur = "klasor" ? r.yol : tasinan[1])
        return
    }
    j := blok.Length
    while j >= 1
        g.ogeler.RemoveAt(blok[j]), j--
    pos := 0
    for i, o in g.ogeler
        if Ayni(o, capa)
            pos := i
    g.ogeler.InsertAt(yon < 0 ? pos : pos + 1, tasinan*)
    KirliYap()
    if k.tur = "klasor" {
        ListeDoldur(k.yol)
        SB.SetText("  📁 " SonParca(k.yol) " klasörüne taşındı  —  kaydetmek için Ctrl+S, geri almak için Ctrl+Z")
    } else {
        ListeDoldur(r.tur = "klasor" ? r.yol : tasinan[1])
        SB.SetText("  ↕ Taşındı  —  kaydetmek için Ctrl+S, geri almak için Ctrl+Z")
    }
}

ObjHasValue(dizi, deger) {
    for v in dizi
        if Ayni(v, deger)
            return true
    return false
}

SatirBlogu(r) {
    if r.tur = "oge"
        return [r.i]
    liste := []
    for i, o in r.g.ogeler
        if YolIcinde(OgeYolu(o), r.yol) && OgeYolu(o) != ""
            liste.Push(i)
    return liste
}

; yeni öğenin gireceği sıra: seçili satırın (bloğunun) arkası, yoksa görünümün sonu
EklemeSirasi() {
    r := SeciliSatir()
    if IsObject(r) && Ayni(r.g, SeciliGrup) {
        b := SatirBlogu(r)
        return b[b.Length] + 1
    }
    son := 0
    for i, o in SeciliGrup.ogeler
        if YolIcinde(OgeYolu(o), SeciliYol)
            son := i
    return son ? son + 1 : SeciliGrup.ogeler.Length + 1
}

OgeEkle(ayrac) {
    global SeciliGrup, SeciliYol
    GeriAlKaydet()
    if !IsObject(SeciliGrup) {
        MsgBox("Önce soldan bir kısayol seç.", "Kısayol Yöneticisi")
        return
    }
    ; Yeni mesaj, listede SEÇİLİ olan mesajın hemen altına, onun kısayoluna ve klasörüne eklenir.
    ; (Seçim, arama temizlenmeden ÖNCE okunur; yoksa liste yenilenip yanlış satır alınıyordu.)
    r := SeciliSatir()
    if IsObject(r) && r.tur = "oge" && (Trim(edAra.Value) != "" || !Ayni(r.g, SeciliGrup)) {
        SeciliGrup := r.g                                   ; arama sonucundan seçildiyse onun yeri
        SeciliYol := OgeYolu(r.g.ogeler[r.i])
    }
    g := SeciliGrup
    ; açık klasör artık yoksa (silinmiş / taşınmış) kısayolun en üstüne ekle
    if SeciliYol != "" {
        bulundu := false
        for p in Klasorler(g)
            if p == SeciliYol
                bulundu := true
        if !bulundu
            SeciliYol := ""
    }
    if IsObject(r) && Ayni(r.g, g) {
        b := SatirBlogu(r)
        poz := b[b.Length] + 1                              ; seçili satırın (ya da klasörün) hemen altı
    } else {
        son := 0                                            ; seçim yoksa: açık klasörün en altı
        for i, o in g.ogeler
            if YolIcinde(OgeYolu(o), SeciliYol)
                son := i
        poz := son ? son + 1 : g.ogeler.Length + 1
    }
    if ayrac
        yeni := {sep: true, etiket: SeciliYol, metin: ""}
    else
        yeni := {sep: false, etiket: EtiketKur(SeciliYol, ""), metin: "Yeni mesaj"}
    g.ogeler.InsertAt(poz, yeni)
    KirliYap()
    ddTasi.Delete()
    for gr in Gruplar
        ddTasi.Add([gr.ad])
    ToplamGuncelle()
    KlasoreGit(g, SeciliYol, yeni)                          ; tam o kısayol/klasör açılır, yeni mesaj seçili gelir
    if !ayrac {
        edMetin.Focus()
        SendMessage(0xB1, 0, -1, edMetin)   ; tüm metni seç
    }
}

; ------------------------------------------------------------
;  Düzenli metin sorma penceresi (InputBox yerine) — tema renkli şerit, simge, başlık,
;  açıklama, kutu, hata satırı, İptal / onay düğmeleri.
;  dogrula: (yazı) => "" ise kabul, değilse hata mesajı gösterilir ve pencere açık kalır.
;  Dönen: yazılan metin (kırpılmış)  ya da  vazgeçilirse ""
; ------------------------------------------------------------
MetinSor(baslik, aciklama, ikonYazi := "📁", varsayilan := "", onay := "Tamam", dogrula := "", ipucu := "") {
    sonuc := "", tamam := false
    sahip := (IsSet(G) && IsObject(G) && WinExist("ahk_id " G.Hwnd)) ? G : ""
    mg := Gui((sahip ? "+Owner" sahip.Hwnd " " : "") "-MinimizeBox", baslik)
    mg.SetFont("s10", "Segoe UI")
    serit := mg.Add("Text", "x0 y0 w6 h400")
    mg.SetFont("s24")
    ikon := mg.Add("Text", "x24 y18 w48 h48 Center", ikonYazi)
    mg.SetFont("s13 bold")
    TemaBaslik(mg.Add("Text", "x84 y18 w320", baslik))
    mg.SetFont("s10 norm")
    TemaSoluk(mg.Add("Text", "x84 y+4 w320 cGray", aciklama))
    ed := mg.Add("Edit", "x84 y+12 w320 h28", varsayilan)
    if ipucu != ""
        DllCall("SendMessage", "Ptr", ed.Hwnd, "UInt", 0x1501, "Ptr", 1, "WStr", ipucu)   ; EM_SETCUEBANNER (soluk örnek yazı)
    mg.SetFont("s9 bold")
    hata := mg.Add("Text", "x84 y+6 w320 h18 cC62828", "")
    mg.SetFont("s10 norm")
    iptal := mg.Add("Button", "x184 y+10 w106 h32", "İptal")
    mg.SetFont("s10 bold")
    ok := mg.Add("Button", "x298 yp w106 h32 Default", onay)
    mg.SetFont("s10 norm")
    ok.GetPos(, &oy, , &oh)
    serit.Move(, , , oy + oh + 18)

    Onayla(*) {
        t := Trim(ed.Value)
        if t = "" {
            hata.Value := "✖  Bir ad yazmalısın"
            ed.Focus()
            return
        }
        if IsObject(dogrula) && (h := dogrula(t)) != "" {
            hata.Value := "✖  " h
            ed.Focus()
            SendMessage(0xB1, 0, -1, ed)
            return
        }
        sonuc := t, tamam := true
        mg.Destroy()
    }
    ok.OnEvent("Click", Onayla)
    iptal.OnEvent("Click", (*) => mg.Destroy())
    ed.OnEvent("Change", (*) => (hata.Value := ""))
    mg.OnEvent("Close", (*) => mg.Destroy())
    mg.OnEvent("Escape", (*) => mg.Destroy())
    TemaUygula(mg)
    PencereSimgesi(mg)
    TemaAtla[hata.Hwnd] := true
    hata.SetFont("cC62828")
    serit.Opt("Background" AktifTema().vurgu)
    ikon.SetFont("c" AktifTema().vurgu)
    hwnd := mg.Hwnd
    if sahip
        sahip.Opt("+Disabled")
    EkrandaGoster(mg, "w428 h" (oy + oh + 18))
    ed.Focus()
    SendMessage(0xB1, 0, -1, ed)                  ; varsayılan yazının tamamı seçili
    WinWaitClose("ahk_id " hwnd)
    if sahip {
        sahip.Opt("-Disabled")
        WinActivate("ahk_id " sahip.Hwnd)
    }
    return tamam ? sonuc : ""
}

KlasorEkle() {
    GeriAlKaydet()
    if !IsObject(SeciliGrup) {
        MsgBox("Önce soldan bir kısayol seç.", "Kısayol Yöneticisi")
        return
    }
    nereye := SeciliYol != "" ? "📁 " SeciliYol " klasörünün içine eklenecek." : SeciliGrup.ad " kısayolunun içine eklenecek."
    Varmi(t) {
        y := SeciliYol = "" ? StrReplace(t, "/", "-") : SeciliYol "/" StrReplace(t, "/", "-")
        for p in Klasorler(SeciliGrup)
            if p = y
                return "Bu adda bir klasör zaten var"
        return ""
    }
    ad := MetinSor("Yeni klasör", nereye, "📁", "", "Oluştur", Varmi, "ör. Bonus, Çekim, Hesap")
    ad := Trim(StrReplace(ad, "/", "-"))
    if ad = ""
        return
    yol := SeciliYol = "" ? ad : SeciliYol "/" ad
    if Trim(edAra.Value) != ""
        edAra.Value := ""
    yeni := {sep: false, etiket: yol "/", metin: "Yeni mesaj"}
    SeciliGrup.ogeler.InsertAt(EklemeSirasi(), yeni)
    KirliYap()
    KlasoreGit(SeciliGrup, yol, yeni)
    edMetin.Focus()
    SendMessage(0xB1, 0, -1, edMetin)
    SB.SetText("  📁 " ad " oluşturuldu. Klasör, içinde en az bir mesaj olduğu sürece görünür.")
}

KlasorAdlandir(g, yol) {
    GeriAlKaydet()
    Varmi(t) {
        y := UstYol(yol) = "" ? StrReplace(t, "/", "-") : UstYol(yol) "/" StrReplace(t, "/", "-")
        if y == yol
            return ""
        for p in Klasorler(g)
            if p = y
                return "Bu adda bir klasör zaten var"
        return ""
    }
    ad := MetinSor("Klasörü yeniden adlandır", "📁 " yol, "✏", SonParca(yol), "Kaydet", Varmi)
    ad := Trim(StrReplace(ad, "/", "-"))
    if ad = "" || ad == SonParca(yol)
        return
    yeniYol := UstYol(yol) = "" ? ad : UstYol(yol) "/" ad
    KlasorYolDegistir(g, yol, yeniYol)
    KirliYap()
    KlasoreGit(g, yeniYol)
}

KlasorYolDegistir(g, eski, yeni) {
    global SeciliYol
    for o in g.ogeler {
        ya := YolAyir(o), p := ya[1]
        if p != "" && YolIcinde(p, eski) {
            np := YolTemizle(yeni SubStr(p, StrLen(eski) + 1))
            o.etiket := EtiketKur(np, ya[2], o.sep)
            if !o.sep && np != "" && ya[2] = ""
                o.etiket := np "/"
        }
    }
    if Ayni(g, SeciliGrup) && SeciliYol != "" && YolIcinde(SeciliYol, eski)
        SeciliYol := YolTemizle(yeni SubStr(SeciliYol, StrLen(eski) + 1))
}

KlasorKaldir(g, yol, sil) {
    GeriAlKaydet()
    n := KlasordekiMesajSayisi(g, yol)
    if sil {
        if MsgBox("📁 " SonParca(yol) " klasörü ve içindeki " n " mesaj SİLİNSİN mi?", "Klasörü sil", "YesNo Icon! Default2") != "Yes"
            return
        i := g.ogeler.Length
        while i >= 1 {
            p := OgeYolu(g.ogeler[i])
            if p != "" && YolIcinde(p, yol)
                g.ogeler.RemoveAt(i)
            i--
        }
    } else {
        if MsgBox("📁 " SonParca(yol) " klasörü kaldırılsın mı?`nİçindeki " n " mesaj bir üst seviyeye çıkar, silinmez.", "Klasörü kaldır", "YesNo Icon?") != "Yes"
            return
        KlasorYolDegistir(g, yol, UstYol(yol))
    }
    KirliYap()
    KlasoreGit(g, UstYol(yol))
}

OgeSil() {
    GeriAlKaydet()
    r := SeciliSatir()
    if !IsObject(r)
        return
    if r.tur = "klasor" {
        cevap := MsgBox("📁 " SonParca(r.yol) " klasörü seçili.`n`nEVET  →  klasörü ve içindeki mesajları sil`nHAYIR  →  sadece klasörü kaldır (mesajlar dışarı çıkar)`nİPTAL  →  vazgeç"
                       , "Klasör", "YesNoCancel Icon? Default3")
        if cevap = "Cancel"
            return
        KlasorKaldir(r.g, r.yol, cevap = "Yes")
        return
    }
    o := r.g.ogeler[r.i]
    if !o.sep && MsgBox("Bu mesaj silinsin mi?`n`n" SubStr(Onizleme(o.metin), 1, 150), "Kısayol Yöneticisi", "YesNo Icon? Default2") != "Yes"
        return
    row := lv.GetNext()
    r.g.ogeler.RemoveAt(r.i)
    KirliYap()
    Yenile()
    if lv.GetCount()
        lv.Modify(Min(row, lv.GetCount()), "Select Focus Vis"), SatirYukle(Min(row, lv.GetCount()))
}

OgeTasi(yon) {
    GeriAlKaydet()
    if Trim(edAra.Value) != "" {
        SB.SetText("  Sıralamak için önce aramayı temizle")
        return
    }
    row := lv.GetNext()
    if !row
        return
    komsu := row + yon
    if komsu < 1 || komsu > Satirlar.Length
        return
    r := Satirlar[row], k := Satirlar[komsu], g := r.g
    blok := SatirBlogu(r), kblok := SatirBlogu(k)
    tasinan := []
    for i in blok
        tasinan.Push(g.ogeler[i])
    capa := g.ogeler[yon < 0 ? kblok[1] : kblok[kblok.Length]]
    j := blok.Length
    while j >= 1
        g.ogeler.RemoveAt(blok[j]), j--
    pos := 0
    for i, o in g.ogeler
        if Ayni(o, capa)
            pos := i
    g.ogeler.InsertAt(yon < 0 ? pos : pos + 1, tasinan*)
    KirliYap()
    ListeDoldur(r.tur = "klasor" ? r.yol : tasinan[1])
}

GrubaTasi() {
    if Yukleniyor
        return
    GeriAlKaydet()
    r := SeciliSatir()
    if !IsObject(r) || r.tur != "oge" || !ddTasi.Value
        return
    hedef := Gruplar[ddTasi.Value]
    if Ayni(hedef, r.g)
        return
    o := r.g.ogeler.RemoveAt(r.i)
    hedef.ogeler.Push(o)
    KirliYap()
    KlasoreGit(hedef, OgeYolu(o), o)
    SB.SetText("  Mesaj " hedef.ad " kısayolunun sonuna taşındı")
}

PanoyaKopyala() {
    if IsObject(SeciliOge) && !SeciliOge.sep {
        A_Clipboard := SeciliOge.metin
        SB.SetText("  Mesaj panoya kopyalandı")
    }
}

; QuickTextPaste tarzı kısayol seçici:  [Sol Windows Tuşu ▾] + [C ▾] [<?] [Ekle]
KisayolSor(baslik, varsayilan := "", eylem := "Ekle", haric := "") {
    onAdlar := ["Sol Windows Tuşu", "Sağ Windows Tuşu", "Ctrl + Alt", "AltGr", "Ctrl + Shift", "Alt + Shift"
              , "Ctrl + Win", "Ctrl", "Alt", "Fare Sol Tuşu", "Fare Orta Tuşu", "Fare Sağ Tuşu", "(yok – sadece F tuşu)"]
    onKod := ["Win", "RWin", "Ctrl+Alt", "AltGr", "Ctrl+Shift", "Alt+Shift"
           , "Ctrl+Win", "Ctrl", "Alt", "Fare-Sol", "Fare-Orta", "Fare-Sağ", ""]
    tuslar := []
    loop 26
        tuslar.Push(Chr(64 + A_Index))
    loop 10
        tuslar.Push(String(A_Index - 1))
    loop 24
        tuslar.Push("F" A_Index)
    for t in ["Space", "Tab", "Insert", "Delete", "Home", "End", "PgUp", "PgDn", "Numpad0", "Numpad1", "Numpad2"
            , "Numpad3", "Numpad4", "Numpad5", "Numpad6", "Numpad7", "Numpad8", "Numpad9"]
        tuslar.Push(t)

    ; mevcut kısayolu listelerde seç
    s1 := 1, s2 := 1
    if varsayilan != "" {
        p := InStr(varsayilan, "+", , -1)
        on := p ? SubStr(varsayilan, 1, p - 1) : "", tus := p ? SubStr(varsayilan, p + 1) : varsayilan
        on := RegExReplace(on, "i)^(L-?Win|LWin)$", "Win"), on := RegExReplace(on, "i)^R-Win$", "RWin")
        for i, k in onKod
            if StrLower(k) = StrLower(on)
                s1 := i
        for i, t in tuslar
            if StrLower(t) = StrLower(tus)
                s2 := i
    }

    sonuc := ""
    ks := Gui("+Owner" G.Hwnd " -MinimizeBox", baslik)
    ks.SetFont("s10", "Segoe UI")
    ks.Add("Text", "x12 y12", "Kısayol:")
    dd1 := ks.Add("DropDownList", "x12 y34 w190 Choose" s1, onAdlar)
    ks.Add("Text", "x+8 yp+4", "+")
    dd2 := ks.Add("DropDownList", "x+8 yp-4 w100 Choose" s2, tuslar)
    bq := ks.Add("Button", "x+8 yp-1 w36 h28", "<?")
    ks.SetFont("s10 bold")
    bOk := ks.Add("Button", "x+14 w110 h28 Default", eylem)
    ks.SetFont("s10 norm")
    bIp := ks.Add("Button", "x+8 w90 h28", "İptal")
    bilgi := ks.Add("Text", "x12 y+12 w600 h40", "")
    dd1.OnEvent("Change", (*) => Kontrol())
    dd2.OnEvent("Change", (*) => Kontrol())
    bq.OnEvent("Click", (*) => Kontrol(true))
    bOk.OnEvent("Click", Tamam)
    bIp.OnEvent("Click", (*) => ks.Destroy())
    ks.OnEvent("Close", (*) => ks.Destroy())
    ks.OnEvent("Escape", (*) => ks.Destroy())
    Kontrol()
    hwnd := ks.Hwnd
    EkrandaGoster(ks)
    WinWaitClose("ahk_id " hwnd)
    return sonuc

    Bilesik() => (onKod[dd1.Value] = "" ? "" : onKod[dd1.Value] "+") tuslar[dd2.Value]

    ; seçilen kısayol geçerli mi, Windows'un ya da başka bir grubun mu?
    Kontrol(ayrinti := false) {
        ad := Bilesik(), hk := KisayolCevir(ad)
        if hk = "" {
            bilgi.Opt("cC62828")
            bilgi.Value := "✖ " ad " olmaz. Tek başına harf/rakam kısayol yapılamaz (F tuşları olabilir)."
            return false
        }
        for g in Gruplar
            if g.hk = hk && !Ayni(g, haric) {
                bilgi.Opt("cC62828")
                bilgi.Value := "✖ " ad " zaten kullanılıyor (" GrupMesajSayisi(g) " mesajlı grup)."
                return false
            }
        if RegExMatch(hk, "^[<>]#l$") {
            bilgi.Opt("cC62828")
            bilgi.Value := "✖ Win+L Windows'un kilit kısayolu, hiçbir program devralamaz."
            return false
        }
        w := WindowsKisayolu(hk)
        if w != "" {
            bilgi.Opt("cE65100")
            bilgi.Value := "⚠ " ad " Windows'ta '" w "' kısayolu. Seçersen bu program devralır."
        } else {
            bilgi.Opt("c2E7D32")
            bilgi.Value := "✔ " ad " boş, kullanılabilir." (ayrinti ? "  (Windows'ta da bu tuşa atanmış bir işlev bilinmiyor.)" : "")
        }
        return true
    }

    Tamam(*) {
        if !Kontrol()
            return
        sonuc := Bilesik()
        ks.Destroy()
    }
}


GrupVarMi(hk, haric := "") {
    for g in Gruplar
        if (g.hk = hk && !Ayni(g, haric))
            return true
    return false
}

GrupEkle() {
    GeriAlKaydet()
    ad := KisayolSor("Yeni kısayol", "", "Ekle")
    if ad = ""
        return
    hk := KisayolCevir(ad)
    g := {ad: ad, hk: hk, ogeler: []}
    Gruplar.Push(g)
    KisayollariKaydet()
    GrupListesiDoldur(Gruplar.Length)
    KirliYap()
}

GrupDegistir() {
    GeriAlKaydet()
    if !IsObject(SeciliGrup)
        return
    if NotMu(SeciliGrup) {
        NotAdlandir(SeciliGrup)
        return
    }
    ad := KisayolSor("Kısayolu değiştir", SeciliGrup.ad, "Değiştir", SeciliGrup)
    if ad = ""
        return
    hk := KisayolCevir(ad)
    SeciliGrup.ad := ad, SeciliGrup.hk := hk
    KisayollariKaydet()
    Yenile()
    KirliYap()
}

GrupSil() {
    GeriAlKaydet()
    if !IsObject(SeciliGrup)
        return
    n := GrupMesajSayisi(SeciliGrup)
    if MsgBox(SeciliGrup.ad " ve içindeki " n " mesaj silinsin mi?", "Kısayol Yöneticisi", "YesNo Icon! Default2") != "Yes"
        return
    no := SeciliGrupNo()
    Gruplar.RemoveAt(no)
    KisayollariKaydet()
    GrupListesiDoldur(no)
    KirliYap()
}

; bütün kısayolları (ve isterse çubuk mesajlarını) siler — Kaydet'e basılana kadar dosyaya yazılmaz
TumGruplariSil() {
    global Gruplar
    klavye := 0, cubuk := 0, mesaj := 0, cubukMesaj := 0
    for gr in Gruplar {
        if NotMu(gr)                       ; notlar bu düğmeyle silinmez
            continue
        if SubStr(gr.hk, 1, 6) = "cubuk_"
            cubuk++, cubukMesaj += GrupMesajSayisi(gr)
        else
            klavye++, mesaj += GrupMesajSayisi(gr)
    }
    if !klavye && !cubuk {
        Bildir("Silinecek bir şey yok", "Hiç kısayol yok.", "bilgi")
        return
    }
    sonuc := false, cubukDa := false
    q := Gui("+Owner" G.Hwnd " -MinimizeBox", "Tüm kısayolları sil")
    q.SetFont("s10", "Segoe UI")
    q.SetFont("s13 bold cC62828")
    q.Add("Text", "x20 y16 w460", "⚠  Tüm kısayollar silinsin mi?")
    q.SetFont("s10 norm cDefault")
    q.Add("Text", "x20 y+8 w460", klavye " kısayol ve içindeki " mesaj " mesaj silinecek.")
    cb := q.Add("CheckBox", "x20 y+10 w460" (cubuk ? "" : " Disabled"), "Çubuk mesajlarını da sil  (" cubukMesaj " mesaj)")
    q.SetFont("s9 norm cGray")
    q.Add("Text", "x20 y+10 w460", "Notlar silinmez. Kaydet'e basana kadar dosyaya yazılmaz. Vazgeçersen Ctrl+Z ile geri alabilirsin; kaydedersen eski hâli yedek klasöründe kalır.")
    q.SetFont("s10 bold")
    b1 := q.Add("Button", "x170 y+16 w170 h34", "Hepsini sil")
    q.SetFont("s10 norm")
    b2 := q.Add("Button", "x+10 w130 h34 Default", "Vazgeç")
    b1.OnEvent("Click", Tamam)
    b2.OnEvent("Click", (*) => q.Destroy())
    q.OnEvent("Close", (*) => q.Destroy())
    q.OnEvent("Escape", (*) => q.Destroy())
    try TemaUygula(q)
    try PencereSimgesi(q)
    hwnd := q.Hwnd
    G.Opt("+Disabled")
    EkrandaGoster(q, "w500")
    b2.Focus()
    WinWaitClose("ahk_id " hwnd)
    G.Opt("-Disabled")
    WinActivate("ahk_id " G.Hwnd)
    if !sonuc
        return
    GeriAlKaydet()
    kalan := []
    if !cubukDa
        for gr in Gruplar
            if SubStr(gr.hk, 1, 6) = "cubuk_"
                kalan.Push(gr)
    for gr in Gruplar
        if NotMu(gr)
            kalan.Push(gr)
    Gruplar := kalan
    KisayollariKaydet()
    GrupListesiDoldur(1)
    KirliYap()
    Log("BILGI", "Tüm kısayollar silindi (" klavye " kısayol, " mesaj " mesaj" (cubukDa ? ", çubuk da" : "") ") — henüz kaydedilmedi")
    SB.SetText("  🗑 Tüm kısayollar silindi  —  kaydetmek için Kaydet, geri almak için Ctrl+Z")
    return

    Tamam(*) {
        sonuc := true, cubukDa := cb.Value = 1
        q.Destroy()
    }
}

Kapaniyor(*) {
    if !Kirli
        return
    r := MsgBox("Kaydedilmemiş değişiklikler var. Kaydedilsin mi?", "Kısayol Yöneticisi", "YesNoCancel Icon?")
    if r = "Cancel"
        return true                 ; pencere kapanmasın
    if r = "Yes"
        return !DosyaKaydet()
    DosyaYukle(false)               ; kaydetme -> dosyadaki son hâline dön
    return
}

; ============================================================
;  GÜNCEL ADRES DEĞİŞTİRME
;  Örn: https://www.holiganbet7718.com/ yazınca mesajlardaki
;  holiganbet7696.com, holiganbet7702.com ... -> holiganbet7718.com olur.
;  Linkin geri kalanı (/promotions, /tournaments/all) aynen kalır.
;  Rakamsız adreslere (dekont@holiganbet.com gibi) dokunulmaz.
; ============================================================
KayitliAdres() {
    a := IniRead(AYAR_DOSYASI, "Ayar", "GuncelAdres", "")
    if a != ""
        return a
    ; kayıtlı yoksa mesajlarda geçen ilk adresi göster
    for g in Gruplar
        for o in g.ogeler
            if !o.sep && RegExMatch(o.metin, "i)https?://(?:www\.)?[a-z]+\d+\.[a-z]+/?", &m)
                return m[0]
    return ""
}

AdresGuncelle() {
    GeriAlKaydet()
    giris := Trim(edAdres.Value)
    if !RegExMatch(giris, "i)^(?:https?://)?(?:www\.)?(([a-z]+)\d+(\.[a-z.]+))", &m) {
        MsgBox("Adres anlaşılamadı.`nÖrnek: https://www.holiganbet7718.com/", "Güncel adres", "Icon!")
        return
    }
    yeniHost := StrLower(m[1])                          ; holiganbet7718.com
    desen := "i)(?<![a-z0-9])" m[2] "\d+" RegExReplace(m[3], "\.", "\.") "(?![a-z0-9])"

    ; değişecek mesajları ayrıntılı topla
    detay := [], eskiler := Map()
    for g in Gruplar {
        no := 0
        for o in g.ogeler {
            if o.sep
                continue
            no++
            pos := 1, ilk := 0, adet := 0
            while pos := RegExMatch(o.metin, desen, &x, pos) {
                if StrLower(x[0]) != yeniHost {
                    eskiler[StrLower(x[0])] := true, adet++
                    if !ilk
                        ilk := pos
                }
                pos += StrLen(x[0])
            }
            if adet {
                bas := Max(1, ilk - 40)
                parca := SubStr(o.metin, bas, 120)
                parca := (bas > 1 ? "…" : "") Onizleme(parca) (bas + 120 <= StrLen(o.metin) ? "…" : "")
                ya := YolAyir(o)
                detay.Push({g: g, o: o, no: no, yol: ya[1], ad: ya[2], adet: adet
                          , once: parca, sonra: RegExReplace(parca, desen, yeniHost)})
            }
        }
    }
    if !detay.Length {
        IniWrite(giris, AYAR_DOSYASI, "Ayar", "GuncelAdres")
        MsgBox("Değişecek eski adres bulunamadı. Mesajlar zaten " yeniHost " kullanıyor.", "Güncel adres", "Iconi")
        return
    }
    if !AdresOnayGoster(detay, eskiler, yeniHost)
        return

    for d in detay
        d.o.metin := RegExReplace(d.o.metin, desen, yeniHost)
    IniWrite(giris, AYAR_DOSYASI, "Ayar", "GuncelAdres")
    Log("BILGI", "Güncel adres " yeniHost " yapıldı (" detay.Length " mesaj)")
    ListeDoldur(SeciliOge)
    if DosyaKaydet()
        SB.SetText("  " detay.Length " mesajda adres " yeniHost " olarak güncellendi ve kaydedildi")
}

; hangi kısayolun hangi mesajı değişecek: tablo halinde gösterir, onay ister
AdresOnayGoster(detay, eskiler, yeniHost) {
    sonuc := false
    eskiYazi := ""
    for e in eskiler
        eskiYazi .= (eskiYazi = "" ? "" : ",  ") e
    og := Gui("+Owner" G.Hwnd " +Resize +MinSize700x400", "Güncel adres – değişecek mesajlar")
    og.SetFont("s10", "Segoe UI")
    og.Add("Text", "x12 y10 w1000", detay.Length " mesajda adres değişecek:   " eskiYazi "   →   " yeniHost)
    olv := og.Add("ListView", "x12 y36 w1060 h420 Grid", ["Kısayol", "#", "Klasör", "Etiket", "Şu an", "Güncellenince"])
    for d in detay
        olv.Add(, d.g.ad, d.no, d.yol, d.ad, d.once, d.sonra)
    olv.ModifyCol(1, 70), olv.ModifyCol(2, 40), olv.ModifyCol(3, 140), olv.ModifyCol(4, 150)
    olv.ModifyCol(5, 330), olv.ModifyCol(6, 330)
    og.SetFont("s10 bold", "Segoe UI")
    b1 := og.Add("Button", "x12 y466 w200 h32 Default", "✔ Güncelle (" detay.Length " mesaj)")
    og.SetFont("s10 norm", "Segoe UI")
    b2 := og.Add("Button", "x+10 w120 h32", "Vazgeç")
    b1.OnEvent("Click", Tamam)
    b2.OnEvent("Click", (*) => og.Destroy())
    og.OnEvent("Close", (*) => og.Destroy())
    og.OnEvent("Escape", (*) => og.Destroy())
    og.OnEvent("Size", Boyut)
    hwnd := og.Hwnd
    G.Opt("+Disabled")
    EkrandaGoster(og, "w1084 h510")
    WinWaitClose("ahk_id " hwnd)
    G.Opt("-Disabled")
    WinActivate("ahk_id " G.Hwnd)
    return sonuc

    Tamam(*) {
        sonuc := true
        og.Destroy()
    }
    Boyut(gui, mm, w, h) {
        if mm = -1
            return
        olv.Move(, , w - 24, h - 90)
        b1.Move(12, h - 44), b2.Move(222, h - 44)
        olv.ModifyCol(5, (w - 24 - 400 - 25) // 2), olv.ModifyCol(6, (w - 24 - 400 - 25) // 2)
    }
}

; ============================================================
;  YARDIMCI PENCERELER
; ============================================================
WinUyariOnay(ad, hk) {
    if RegExMatch(hk, "^[<>]#l$") {
        MsgBox(ad " Windows'un kilit kısayoludur, hiçbir program devralamaz. Başka bir tuş seç.", "Kısayol", "Icon!")
        return false
    }
    w := WindowsKisayolu(hk)
    if w = ""
        return true
    return MsgBox(ad " Windows'un kendi kısayolu (" w ").`nBu program onu devralacak, Windows'taki işlevi çalışmaz.`n`nDevam edilsin mi?"
                , "Kısayol", "YesNo Icon! Default2") = "Yes"
}

GrupDisaAktar() {
    if !IsObject(SeciliGrup)
        return
    f := FileSelect("S16", A_Desktop "\" RegExReplace(SeciliGrup.ad, "[^A-Za-z0-9+-]", "_") ".txt", "Dışa aktar", "Metin dosyası (*.txt)")
    if f = ""
        return
    if !RegExMatch(f, "i)\.txt$")
        f .= ".txt"
    try {
        DosyaYaz(f, Serilestir([SeciliGrup]))
        SB.SetText("  " SeciliGrup.ad " dışa aktarıldı: " f)
    } catch as e
        Log("HATA", "Dışa aktarılamadı: " e.Message)
}

KodYardimi() {
    MsgBox("Mesajın içine yazabileceğin kodlar (QuickTextPaste ile aynı):`n`n"
        . "TUŞLAR`n"
        . "  %send_enter%      Enter'a basar (mesajı gönderir)`n"
        . "  %send_tab%        Tab'a basar`n"
        . "  %send_shifttab%   Shift+Tab'a basar`n"
        . "  %TAB%             metne sekme karakteri koyar`n"
        . "  %sleep_200%       200 ms bekler (sayı istediğin gibi)`n`n"
        . "PANO`n"
        . "  %pptxt%           panodaki metni koyar`n"
        . "  %isim%            LiveChat'te açık sohbetteki üyenin adı (örn. %isim% Bey, merhabalar)`n"
        . "  %hitap%           Bey / Hanım sorar: B = Bey, H = Hanım (örn. %isim% %hitap%, merhabalar)`n`n"
        . "TARİH / SAAT`n"
        . "  %DD%.%MM%.%YYYY%  bugünün tarihi (11.10.2026)`n"
        . "  %hh%:%mm%         saat (14:05)`n"
        . "  %DDDD%  %MMMM%    gün ve ay adı (Pazar, Ekim)`n"
        . "  %LDF%             uzun tarih    %SDF%  kısa tarih`n"
        . "  %d+1%%DD%.%MM%    yarının tarihi  (%d+-1% dün)`n"
        . "  %mld%%DD%.%MM%    ayın son günü   (%mfd% ilk günü)`n"
        . "  %CW%              hafta numarası`n"
        . "  %C%               takvimden tarih seçtirir`n"
        . "  %T%               yapıştırmadan önce saat/metin sorar`n`n"
        . "Tanınmayan %...% yazıları olduğu gibi bırakılır (%50 gibi).", "Kodlar yardımı", "Iconi")
}

; ---------- Hata günlüğü penceresi ----------
LogGoster() {
    global LogG, LogEd, LogBtn
    if !IsSet(LogG) || !IsObject(LogG) {
        LogG := Gui("+Resize +MinSize560x300", "Hata günlüğü")
        LogG.SetFont("s9", "Consolas")
        LogEd := LogG.Add("Edit", "x10 y10 w760 h400 ReadOnly Multi VScroll HScroll -Wrap")
        LogG.SetFont("s10", "Segoe UI")
        LogBtn := [LogG.Add("Button", "w110 h30", "Tümünü göster")
                 , LogG.Add("Button", "w130 h30", "Sadece hatalar")
                 , LogG.Add("Button", "w100 h30", "Temizle")
                 , LogG.Add("Button", "w150 h30", "Not Defteri'nde aç")]
        LogBtn[1].OnEvent("Click", (*) => LogDoldur(false))
        LogBtn[2].OnEvent("Click", (*) => LogDoldur(true))
        LogBtn[3].OnEvent("Click", (*) => LogTemizle())
        LogBtn[4].OnEvent("Click", (*) => FileExist(LOG_DOSYASI) ? Run('notepad.exe "' LOG_DOSYASI '"') : 0)
        LogG.OnEvent("Size", LogBoyut)
    }
    TemaUygula(LogG)
    PencereSimgesi(LogG)
    EkrandaGoster(LogG, "w780 h480")
    LogDoldur(false)
}

LogDoldur(sadeceHata) {
    metin := FileExist(LOG_DOSYASI) ? DosyaOku(LOG_DOSYASI) : ""
    say := 0, cikti := ""
    for satir in StrSplit(StrReplace(metin, "`r", ""), "`n") {
        if satir = ""
            continue
        hata := InStr(satir, "[HATA]") || InStr(satir, "[UYARI]")
        say += hata ? 1 : 0
        if !sadeceHata || hata
            cikti .= satir "`r`n"
    }
    LogEd.Value := cikti = "" ? "(kayıt yok)" : cikti
    LogG.Title := "Hata günlüğü  —  " say " hata/uyarı"
    SendMessage(0x115, 7, 0, LogEd)      ; en alta kaydır
}

LogTemizle() {
    if MsgBox("Günlük silinsin mi?", "Hata günlüğü", "YesNo Icon? Default2") != "Yes"
        return
    try FileDelete(LOG_DOSYASI)
    Log("BILGI", "Günlük temizlendi")
    LogDoldur(false)
}

LogBoyut(g, mm, w, h) {
    if mm = -1
        return
    LogEd.Move(10, 10, w - 20, h - 60)
    x := 10
    for b in LogBtn {
        b.GetPos(, , &bw)
        b.Move(x, h - 42)
        x += bw + 8
    }
}

; ============================================================
;  NOT DEFTERİ  (notlar.txt, yazdıkça kendiliğinden kaydeder)
;  Ctrl+Win+N  ya da  Araçlar › Not defteri  ya da tepsi menüsü
; ============================================================
NotDefteriAc() {
    global NG, NEd, NDurum, NUst, NBtn
    if !IsSet(NG) || !IsObject(NG) {
        NG := Gui("+Resize +MinSize420x300", "Not Defteri")
        NG.SetFont("s10", "Segoe UI")
        NBtn := [NG.Add("Button", "x10 y8 w140 h28", "🕒 Tarih/saat ekle")
               , NG.Add("Button", "x+6 w130 h28", "Panoya kopyala")
               , NG.Add("Button", "x+6 w150 h28", "Dosyayı klasörde aç")]
        NUst := NG.Add("CheckBox", "x+12 yp+5", "Hep üstte")
        NG.SetFont("s11", "Segoe UI")
        NEd := NG.Add("Edit", "x10 y44 w600 h400 Multi WantReturn WantTab VScroll")
        NG.SetFont("s9", "Segoe UI")
        NDurum := TemaSoluk(NG.Add("Text", "x10 w600 cGray", ""))
        NBtn[1].OnEvent("Click", (*) => NotTarihEkle())
        NBtn[2].OnEvent("Click", (*) => (A_Clipboard := NEd.Value, NDurum.Value := "Panoya kopyalandı"))
        NBtn[3].OnEvent("Click", (*) => Run('explorer.exe /select,"' NotDosyasi() '"'))
        NUst.OnEvent("Click", (*) => NG.Opt((NUst.Value ? "+" : "-") "AlwaysOnTop"))
        NEd.OnEvent("Change", (*) => (NDurum.Value := "yazılıyor…", SetTimer(NotKaydet, -800)))
        NG.OnEvent("Size", NotBoyut)
        NG.OnEvent("Close", (*) => NotKaydet())
        try NEd.Value := StrReplace(DosyaOku(NotDosyasi()), "`r`n", "`n")
        NEd.Value := StrReplace(NEd.Value, "`n", "`r`n")
        NDurum.Value := FileExist(NotDosyasi()) ? "notlar.txt yüklendi" : "Yeni not – yazdıkça kaydedilir"
    }
    TemaUygula(NG)
    PencereSimgesi(NG)
    EkrandaGoster(NG, "w640 h520")
    NEd.Focus()
}

NotDosyasi() => A_ScriptDir "\notlar.txt"

NotKaydet() {
    if !IsSet(NG) || !IsObject(NG)
        return
    try {
        DosyaYaz(NotDosyasi(), StrReplace(NEd.Value, "`r`n", "`n"))
        NDurum.Value := "Kaydedildi  " FormatTime(, "HH:mm:ss")
    } catch as e {
        NDurum.Value := "KAYDEDİLEMEDİ: " e.Message
        Log("HATA", "Not kaydedilemedi: " e.Message)
    }
}

NotTarihEkle() {
    NEd.Focus()
    EditPaste("`r`n— " FormatTime(, "dd.MM.yyyy HH:mm") " —`r`n", NEd)
}

NotBoyut(gui, mm, w, h) {
    if mm = -1
        return
    NEd.Move(10, 44, w - 20, h - 74)
    NDurum.Move(10, h - 24, w - 20)
}

UykuDurumYaz() {
    acik := UykuCalisiyor()
    if !IsSet(AyarK) || !IsObject(AyarK) || !AyarK.Has("UykuDurum")
        return
    d := AyarK["UykuDurum"], bt := AyarK["UykuBtn"], alt := AyarK["UykuAlt"]
    DetectHiddenWindows(true)
    alarm := WinExist("YENİ SOHBET! ahk_class TkTopLevel")
    if alarm
        yazi := "🔔 ALARM!", rk := "C62828", aciklama := (UykuSadecePay() ? "PayPanel'de talep var!" : "Yeni sohbet var!") " Alarmda DEVAM ET (izleme sürer) ya da DURDUR'a bas."
    else if acik
        yazi := "● AÇIK", rk := "2E7D32", aciklama := "⏱  Sonraki okuma:  " UykuKalan " sn   (her " UykuAyarOku().aralik " sn'de bir)"
    else if AYAR.Uyku && A_TickCount - UykuBaslamaZamani < 10000
        yazi := "⏳ BAŞLIYOR", rk := "1565C0", aciklama := "Uyku modu başlatılıyor…"
    else if AYAR.Uyku
        yazi := "⚠ KAPANDI", rk := "E65100", aciklama := "Uyku modu açık ama izleme durmuş. ↻ Yeniden başlat'a bas."
    else
        yazi := "○ KAPALI", rk := "808080", aciklama := "Kapalıyken hiçbir şey izlenmez."
    if d.Value != yazi {
        d.Opt("c" rk)
        d.Value := yazi
    }
    dy := acik ? "■  Uyku modunu durdur" : (AYAR.Uyku ? "↻  Yeniden başlat" : "▶  Uyku modunu başlat")
    if bt.Text != dy
        bt.Text := dy
    if alt.Value != aciklama
        alt.Value := aciklama
    UykuSonucGoster()
}

; Ayarlar'daki büyük düğme ve tepsi menüsü: uyku modunu aç / kapat
; Uyku modu başlarken okunacak alanları seçtir:
;   Ekran okuma (OCR) seçiliyse önce LiveChat'teki «My chats» yazısı,
;   PayPanel de izleniyorsa ardından PayPanel'deki talep alanı.
UykuBaslamaAlanlari() {
    a := UykuAyarOku()
    ocr := a.lc_aktif && AYAR.UykuYontem = "ocr"
    sira := 0
    if ocr {
        sira++
        c := AlanSecSor((a.pay_aktif ? "1/2  " : "") "LiveChat alanını seç"
            , "LiveChat'te «My chats (0)» yazısının çevresini fareyle sürükleyerek çiz.`nLiveChat ekranda açık ve görünür olsun."
            , a.x2 > a.x1 + 5 && a.y2 > a.y1 + 5)
        if c = ""
            return false
        if c = "sec" {
            k := AlanSecGizli("LiveChat: «My chats» yazısının çevresini seç   •   İptal: ESC")
            if !IsObject(k)
                return false
            a.x1 := k[1], a.y1 := k[2], a.x2 := k[3], a.y2 := k[4], a.secili := ""
            UykuAyarYaz(a)
        }
    }
    if a.pay_aktif {
        c := AlanSecSor((ocr ? "2/2  " : "") "PayPanel alanını seç"
            , "PayPanel'de yatırım / çekim taleplerinin göründüğü yeri fareyle sürükleyerek çiz.`nPayPanel ekranda açık ve görünür olsun."
            , a.px2 > a.px1 + 5 && a.py2 > a.py1 + 5)
        if c = ""
            return false
        if c = "sec" {
            k := AlanSecGizli("PayPanel: yatırım / çekim taleplerinin göründüğü yeri seç   •   İptal: ESC")
            if !IsObject(k)
                return false
            a.px1 := k[1], a.py1 := k[2], a.px2 := k[3], a.py2 := k[4]
            UykuAyarYaz(a)
        }
    }
    try UykuFormaYukle()                              ; panel açıksa yeni koordinatları göster
    return true
}

; programın penceresini gizleyip ekrandan alan seçtirir
AlanSecGizli(ipucu) {
    gorunur := IsSet(G) && IsObject(G) && DllCall("IsWindowVisible", "Ptr", G.Hwnd)
    if gorunur {
        G.Hide()
        Sleep(250)
    }
    k := EkrandanAlanSec(ipucu)
    if gorunur
        G.Show()
    return k
}

; "Alanı seç / Eskisini kullan / Vazgeç" sorusu  ->  "sec" | "eski" | ""
AlanSecSor(baslik, mesaj, eskiVar) {
    sonuc := {v: ""}                                 ; iç fonksiyonlar yazabilsin diye nesne
    sahip := (IsSet(G) && IsObject(G) && WinExist("ahk_id " G.Hwnd)) ? G : ""
    bg := Gui((sahip ? "+Owner" sahip.Hwnd " " : "") "-MinimizeBox +AlwaysOnTop", "Uyku modu")
    bg.SetFont("s10", "Segoe UI")
    serit := bg.Add("Text", "x0 y0 w6 h150")
    bg.SetFont("s26 bold")
    ikon := bg.Add("Text", "x26 y22 w48 h48 Center", "⛶")
    bg.SetFont("s13 bold")
    bg.Add("Text", "x84 y22 w380", baslik)
    bg.SetFont("s10 norm")
    yazi := bg.Add("Text", "x84 y+6 w380", mesaj)
    yazi.GetPos(, &yy, , &yh)
    by := Max(yy + yh + 22, 96)
    bg.SetFont("s10 bold")
    bSec := bg.Add("Button", "x" (eskiVar ? 104 : 234) " y" by " w130 h32 Default", "Alanı seç")
    bg.SetFont("s10 norm")
    if eskiVar {
        bEski := bg.Add("Button", "x+10 w130 h32", "Eskisini kullan")
        bEski.OnEvent("Click", (*) => (sonuc.v := "eski", bg.Destroy()))
    }
    bIptal := bg.Add("Button", "x+10 w100 h32", "Vazgeç")
    bSec.OnEvent("Click", (*) => (sonuc.v := "sec", bg.Destroy()))
    bIptal.OnEvent("Click", (*) => bg.Destroy())
    bg.OnEvent("Close", (*) => bg.Destroy())
    bg.OnEvent("Escape", (*) => bg.Destroy())
    TemaUygula(bg)
    PencereSimgesi(bg)
    serit.Move(, , , by + 50)
    serit.Opt("Background1565C0")
    ikon.SetFont("c1565C0")
    hwnd := bg.Hwnd
    if sahip
        sahip.Opt("+Disabled")
    EkrandaGoster(bg, "w484 h" by + 50)
    bSec.Focus()
    WinWaitClose("ahk_id " hwnd)
    if sahip {
        sahip.Opt("-Disabled")
        if sonuc.v != "sec"
            try WinActivate("ahk_id " sahip.Hwnd)
    }
    return sonuc.v
}

UykuDegistir() {
    if UykuCalisiyor() {
        UykuDurdur()
        AYAR.Uyku := false
    } else if UykuBaslamaAlanlari() && UykuBaslat()
        AYAR.Uyku := true
    AyarYaz("UykuModu", AYAR.Uyku ? 1 : 0)
    TrayTip(AYAR.Uyku ? "Uyku modu AÇIK – " (UykuSadecePay() ? "PayPanel" : "My chats") " izleniyor" : "Uyku modu kapalı", "Kısayol")
    UykuDurumYaz()
    SetTimer(UykuDurumYaz, -1500)
}




; ------------------------------------------------------------
;  Uyku modu ayar paneli (uyku\uyuma_ayar.json ile çalışır)
; ------------------------------------------------------------
UykuFormaYukle() {
    global UykuYukleniyor := true
    a := UykuAyarOku()
    AyarK["U_Yontem"].Choose(AYAR.UykuYontem = "ocr" ? 2 : 1)
    for k in ["x1", "y1", "x2", "y2"]
        AyarK["U_" k].Value := a.%k%
    AyarK["U_Aralik"].Value := a.aralik
    NtfyListesiDoldur(a.ntfy)
    AyarK["U_NtfyAktif"].Value := a.ntfy_aktif ? 1 : 0
    AyarK["U_Izle"].Choose(!a.pay_aktif ? 1 : a.lc_aktif ? 2 : 3)
    for k in ["px1", "py1", "px2", "py2"]
        AyarK["U_" k].Value := a.%k%
    AyarK["U_Seviye"].Choose(1)
    for i, sv in SesSeviyeleri()
        if sv[2] = a.ses_seviye
            AyarK["U_Seviye"].Choose(i)
    for i, ss in AlarmSesleri()
        if ss[2] = a.alarm_sesi
            AyarK["U_Ses"].Choose(i)
    UykuYukleniyor := false
    UykuOcrDuzenle()
}

; "Ne izlensin" listesi: 1 = LiveChat, 2 = ikisi, 3 = sadece PayPanel
UykuIzleSecenekleri() => ["LiveChat — yeni sohbetler", "LiveChat + PayPanel", "Sadece PayPanel — yatırım / çekim talepleri"]
UykuPaySecili() => AyarK["U_Izle"].Value >= 2
UykuLcSecili() => AyarK["U_Izle"].Value != 3

UykuIzleSec(*) {
    UykuAyarKaydet()
    if !UykuLcSecili()                                ; OCR paketlerinin kurulu olduğu Python'u bir sonraki başlatmada yeniden ara
        try IniDelete(AYAR_DOSYASI, "Ayar", "PythonYolu")
    UykuOcrDuzenle()
    UykuSonucGoster()
    DllCall("RedrawWindow", "Ptr", G.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x485)
    secim := AyarK["U_Izle"].Value
    Log("BILGI", "Uyku modu ne izliyor: " AyarK["U_Izle"].Text)
    SB.SetText(secim = 1 ? "  PayPanel izlenmiyor, sadece LiveChat izlenecek"
        : (secim = 2 ? "  💰 PayPanel de izlenecek" : "  💰 Sadece PayPanel izlenecek, LiveChat'e bakılmayacak")
          . (UykuPayHazir() ? "" : " — alanı uyku modunu başlatırken (ya da Ayarlar › «Ekrandan seç» ile) seçeceksin"))
}

; okuma yöntemi değişti: sayfadan oku / ekran okuma (OCR)
UykuYontemSec(*) {
    AYAR.UykuYontem := AyarK["U_Yontem"].Value = 2 ? "ocr" : "sayfa"
    AyarYaz("UykuYontem", AYAR.UykuYontem)
    SB.SetText(AYAR.UykuYontem = "sayfa"
        ? "  📖 Uyku modu LiveChat sayfasından okuyacak (ekran okunmaz) — «Sayfayı test et» ile dene"
        : "  🖼 Uyku modu ekranı okuyacak (OCR) — okuma alanını seç, eksik parça için «🔧 Kontrol et»")
    if AYAR.UykuYontem = "ocr"                        ; OCR paketlerinin kurulu olduğu Python'u bir sonraki başlatmada yeniden ara
        try IniDelete(AYAR_DOSYASI, "Ayar", "PythonYolu")
    Log("BILGI", "Uyku modu okuma yöntemi: " (AYAR.UykuYontem = "sayfa" ? "sayfadan" : "OCR"))
    UykuOcrDuzenle()
    DllCall("RedrawWindow", "Ptr", G.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x485)
}

; koordinat / aralık kutusu değişince json'a yaz (Python bir sonraki okumada kullanır)
UykuAyarKaydet() {
    if IsSet(UykuYukleniyor) && UykuYukleniyor
        return
    a := UykuAyarOku()
    for k in ["x1", "y1", "x2", "y2"]
        if IsNumber(AyarK["U_" k].Value)
            a.%k% := Integer(AyarK["U_" k].Value)
    if IsNumber(AyarK["U_Aralik"].Value)
        a.aralik := Max(3, Integer(AyarK["U_Aralik"].Value))
    a.ntfy := Trim(AyarK["U_Ntfy"].Text)
    if a.ntfy = NtfyKapali()
        a.ntfy := ""
    a.ntfy_aktif := AyarK["U_NtfyAktif"].Value = 1
    a.pay_aktif := UykuPaySecili(), a.lc_aktif := UykuLcSecili()
    for k in ["px1", "py1", "px2", "py2"]
        if IsNumber(AyarK["U_" k].Value)
            a.%k% := Integer(AyarK["U_" k].Value)
    if AyarK["U_Seviye"].Value
        a.ses_seviye := SesSeviyeleri()[AyarK["U_Seviye"].Value][2]
    if AyarK["U_Ses"].Value
        a.alarm_sesi := AlarmSesleri()[AyarK["U_Ses"].Value][2]
    UykuAyarYaz(a)
    SB.SetText("  Uyku modu alanı kaydedildi")
}

; ekranı karartıp fareyle sürükleyerek alan seçtirir
UykuAlanSec() {
    G.Hide()
    Sleep(250)
    sonuc := EkrandanAlanSec()
    G.Show()
    if !IsObject(sonuc)
        return
    AyarK["U_x1"].Value := sonuc[1], AyarK["U_y1"].Value := sonuc[2]
    AyarK["U_x2"].Value := sonuc[3], AyarK["U_y2"].Value := sonuc[4]
    UykuAyarKaydet()
    UykuOku()
}

; PayPanel alanını ekrandan seç
UykuPayAlanSec() {
    G.Hide()
    Sleep(250)
    sonuc := EkrandanAlanSec()
    G.Show()
    if !IsObject(sonuc)
        return
    AyarK["U_px1"].Value := sonuc[1], AyarK["U_py1"].Value := sonuc[2]
    AyarK["U_px2"].Value := sonuc[3], AyarK["U_py2"].Value := sonuc[4]
    UykuAyarKaydet()
    UykuOku()
}

; tek seferlik okuma (Python --oku) -> sonuç birkaç saniyede gelir
UykuOku() {
    UykuAyarKaydet()
    if UykuSimdiOku() {
        k := AyarK[UykuLcSecili() ? "U_Sonuc" : "U_PaySonuc"]
        k.Opt("c1565C0")
        k.Value := "Okunuyor… (birkaç saniye)"
    }
}

UykuSonucGoster() {
    static sonDamga := ""
    try UykuPaySonucGoster()
    if !IsSet(AyarK) || !IsObject(AyarK) || !AyarK.Has("U_Sonuc")
        return
    if !UykuLcSecili() {                             ; sadece PayPanel: sonucu alttaki satırda
        if sonDamga != "pay" {
            sonDamga := "pay"
            AyarK["U_Sonuc"].Opt("c808080")
            AyarK["U_Sonuc"].Value := "LiveChat izlenmiyor (sadece PayPanel)"
            AyarK["U_Zaman"].Value := AyarK["U_Metin"].Value := ""
        }
        return
    }
    if sonDamga = "pay" {
        sonDamga := ""
        AyarK["U_Sonuc"].Value := "Henüz okuma yapılmadı"
    }
    d := UykuDurumOku()
    if !IsObject(d) || d.damga = sonDamga
        return
    sonDamga := d.damga
    if d.durum = "basladi" || d.durum = "durdu"      ; son okumanın sonucu ekranda kalsın
        return
    renkler := Map("ok", d.sayi > 0 ? "C62828" : "2E7D32", "yok", "E65100", "hata", "C62828")
    AyarK["U_Sonuc"].Opt("c" (renkler.Has(d.durum) ? renkler[d.durum] : AktifTema().yazi))
    AyarK["U_Sonuc"].Value := d.mesaj
    AyarK["U_Zaman"].Value := d.zaman != "" ? "Saat: " d.zaman : ""
    AyarK["U_Metin"].Value := "Okunan: " (d.metin != "" ? SubStr(RegExReplace(d.metin, "\s+", " "), 1, 80) : "—")
}


; PayPanel'in son okuması (Son okuma bölümünün altındaki satır)
UykuPaySonucGoster() {
    static sonDamga := ""
    if !IsSet(AyarK) || !IsObject(AyarK) || !AyarK.Has("U_PaySonuc")
        return
    if !UykuPaySecili() {
        if AyarK["U_PaySonuc"].Value != ""
            AyarK["U_PaySonuc"].Value := ""
        sonDamga := ""
        return
    }
    d := UykuPayDurumOku()
    if !IsObject(d) || d.damga = sonDamga
        return
    sonDamga := d.damga
    renk := d.durum != "ok" ? "C62828" : d.talep ? "C62828" : "2E7D32"
    AyarK["U_PaySonuc"].Opt("c" renk)
    AyarK["U_PaySonuc"].Value := "💰 " d.mesaj (d.zaman != "" ? "   (" d.zaman ")" : "")
}

; ============================================================
;  GERİ AL / YİNELE  (Ctrl+Z / Ctrl+Y)
;  Her değişiklikten önce bütün mesajların anlık kopyası alınır.
; ============================================================
Anlik() {
    no := 0
    if IsObject(SeciliGrup) && IsObject(SeciliOge)
        for i, o in SeciliGrup.ogeler
            if Ayni(o, SeciliOge)
                no := i
    return {metin: Serilestir(Gruplar), grup: SeciliGrupNo(), yol: SeciliYol, oge: no}
}

GeriAlKaydet() {
    global GeriYigin, IleriYigin
    a := Anlik()
    if GeriYigin.Length && GeriYigin[GeriYigin.Length].metin == a.metin
        return
    GeriYigin.Push(a)
    if GeriYigin.Length > 100
        GeriYigin.RemoveAt(1)
    IleriYigin := []
}

GeriAl() {
    global GeriYigin, IleriYigin
    simdi := Anlik()
    while GeriYigin.Length && GeriYigin[GeriYigin.Length].metin == simdi.metin
        GeriYigin.Pop()
    if !GeriYigin.Length {
        SB.SetText("  Geri alınacak bir değişiklik yok")
        return
    }
    IleriYigin.Push(simdi)
    AnlikYukle(GeriYigin.Pop())
    SB.SetText("  ↶ Geri alındı  (" GeriYigin.Length " adım daha geri alınabilir — Ctrl+Y ile yinele)")
}

Yinele() {
    global GeriYigin, IleriYigin
    simdi := Anlik()
    while IleriYigin.Length && IleriYigin[IleriYigin.Length].metin == simdi.metin
        IleriYigin.Pop()
    if !IleriYigin.Length {
        SB.SetText("  Yinelenecek bir değişiklik yok")
        return
    }
    GeriYigin.Push(simdi)
    AnlikYukle(IleriYigin.Pop())
    SB.SetText("  ↷ Yinelendi")
}

AnlikYukle(a) {
    global Gruplar, SeciliGrup, SeciliYol, SonYazma
    Gruplar := MetinCoz(a.metin).gruplar
    KisayollariKaydet()
    SeciliGrup := (a.grup >= 1 && a.grup <= Gruplar.Length) ? Gruplar[a.grup] : (Gruplar.Length ? Gruplar[1] : "")
    SeciliYol := a.yol
    oge := (IsObject(SeciliGrup) && a.oge >= 1 && a.oge <= SeciliGrup.ogeler.Length) ? SeciliGrup.ogeler[a.oge] : ""
    SonYazma := 0
    KirliYap()
    Yenile(oge)
}

; ============================================================
;  TEMALAR  (Ayarlar › 🎨 Görünüm)
; ============================================================
; Temalar: sade, kurumsal renkler (Windows 11 / Office tarzı)
;   arka: pencere  kutu: liste/kutu zemini  yazi  soluk: ikincil yazı  vurgu: seçili sekme + başlıklar  sb: durum çubuğu
TemaListesi() => [
    {ad: "Açık",                 arka: "F3F3F3", kutu: "FFFFFF", yazi: "1B1B1B", soluk: "6B6B6B", vurgu: "0F6CBD", sb: "EBEBEB", koyu: 0},
    {ad: "Kurumsal mavi",        arka: "EEF2F7", kutu: "FFFFFF", yazi: "1C2B3A", soluk: "5E6E80", vurgu: "1F4E79", sb: "E1E7EF", koyu: 0},
    {ad: "Grafit",               arka: "ECEEF1", kutu: "FAFBFC", yazi: "202428", soluk: "6A737D", vurgu: "3B4A5C", sb: "E1E4E8", koyu: 0},
    {ad: "Kum  (göz yormaz)",    arka: "F2EEE7", kutu: "FBF9F5", yazi: "2B2722", soluk: "82796C", vurgu: "8A5A2B", sb: "E8E2D6", koyu: 0},
    {ad: "Koyu",                 arka: "1E1E1E", kutu: "262628", yazi: "E4E4E4", soluk: "9D9D9D", vurgu: "5AA9F5", sb: "BDBDBD", koyu: 1},
    {ad: "Gece mavisi",          arka: "0F172A", kutu: "1E293B", yazi: "E2E8F0", soluk: "94A3B8", vurgu: "60A5FA", sb: "A7B4C6", koyu: 1}
]

AktifTema() {
    static eskiAdlar := Map("Açık (beyaz)", "Açık", "Yumuşak gri", "Grafit", "Sepya (göz yormaz)", "Kum  (göz yormaz)")
    if eskiAdlar.Has(AYAR.Tema)                    ; eski tema adı -> yeni karşılığı
        AYAR.Tema := eskiAdlar[AYAR.Tema]
    for t in TemaListesi()
        if t.ad = AYAR.Tema
            return t
    return TemaListesi()[1]
}

TemaSoluk(c) {
    TemaSolukMap[c.Hwnd] := true
    return c
}

TemaBaslik(c) {
    TemaBaslikMap[c.Hwnd] := true
    return c
}

TemaSec(no) {
    AYAR.Tema := TemaListesi()[no].ad
    AyarYaz("Tema", AYAR.Tema)
    TemaUygula(G)
    SekmeRenkle()
    if IsSet(NG) && IsObject(NG)
        try TemaUygula(NG)
    if IsSet(LogG) && IsObject(LogG)
        try TemaUygula(LogG)
    try CubukYenile()
    SB.SetText("  🎨 Tema: " AYAR.Tema)
}

HexBGR(hex) => Integer("0x" SubStr(hex, 5, 2) SubStr(hex, 3, 2) SubStr(hex, 1, 2))

; ad: "" = Windows'un varsayılanı, "*klasik" = temasız (yazı rengi uygulanabilsin), diğer = tema adı
PencereTemasi(h, ad) {
    if ad = ""
        DllCall("uxtheme\SetWindowTheme", "Ptr", h, "Ptr", 0, "Ptr", 0)
    else if ad = "*klasik"
        DllCall("uxtheme\SetWindowTheme", "Ptr", h, "Str", "", "Str", "")
    else
        DllCall("uxtheme\SetWindowTheme", "Ptr", h, "Str", ad, "Ptr", 0)
}

TemaUygula(pen) {
    TemaCizimKur()                      ; düğme / onay kutusu / menü çubuğu çizimi (tema.ahk)
    TemaPencereKaydet(pen.Hwnd)
    t := AktifTema()
    pen.BackColor := t.arka
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", pen.Hwnd, "Int", 20, "Int*", t.koyu, "Int", 4)   ; koyu başlık çubuğu
    for h, c in pen {
        try {
            switch c.Type {
                case "Edit", "ListBox":
                    c.Opt("Background" t.kutu)
                    c.SetFont("c" t.yazi)
                    ; DarkMode_CFD: koyu kenarlık + koyu kaydırma çubuğu (beyaz çerçeve kalmaz)
                    PencereTemasi(h, t.koyu ? "DarkMode_CFD" : "")
                case "ListView":
                    SendMessage(0x1001, 0, HexBGR(t.kutu), c)      ; LVM_SETBKCOLOR
                    SendMessage(0x1026, 0, HexBGR(t.kutu), c)      ; LVM_SETTEXTBKCOLOR
                    SendMessage(0x1024, 0, HexBGR(t.yazi), c)      ; LVM_SETTEXTCOLOR
                    PencereTemasi(h, t.koyu ? "DarkMode_Explorer" : "Explorer")
                    c.Opt(t.koyu ? "-Grid" : "+Grid")             ; koyu temada beyaz ızgara çizgisi olmasın
                    if baslik := SendMessage(0x101F, 0, 0, c)      ; LVM_GETHEADER -> sütun başlıkları
                        PencereTemasi(baslik, t.koyu ? "DarkMode_ItemsView" : "")
                case "TreeView":
                    SendMessage(0x111D, 0, HexBGR(t.kutu), c)      ; TVM_SETBKCOLOR
                    SendMessage(0x111E, 0, HexBGR(t.yazi), c)      ; TVM_SETTEXTCOLOR
                    PencereTemasi(h, t.koyu ? "DarkMode_Explorer" : "Explorer")
                case "DDL", "ComboBox":
                    PencereTemasi(h, t.koyu ? "DarkMode_CFD" : "")
                    try c.Opt("Background" t.kutu)
                    try c.SetFont("c" t.yazi)
                case "Button", "CheckBox", "Radio":
                    ; tema.ahk kendisi çizer (NM_CUSTOMDRAW): Windows'un normal teması açık kalmalı
                    PencereTemasi(h, "")
                case "GroupBox":
                    ; çerçeve yerine sade başlık + ince çizgi (tema.ahk çizer)
                    PencereTemasi(h, "")
                    TemaGrupKur(h)
                    DllCall("InvalidateRect", "Ptr", h, "Ptr", 0, "Int", 1)
                case "Text":
                    if TemaDurumYazilari().Has(h) {             ; durum çubuğu: zeminden bir ton farklı
                        c.Opt("Background" TemaKarisimHex(t.arka, t.koyu ? "FFFFFF" : "000000", 0.035))
                        c.SetFont("c" t.soluk)
                        continue
                    }
                    if TemaCizgiler().Has(h) {                  ; bölüm çizgisi: zeminle yazı arası soluk renk
                        c.Opt("Background" TemaKarisimHex(t.arka, t.soluk, 0.45))
                        continue
                    }
                    if TemaAtla.Has(h)
                        continue
                    c.SetFont("c" (TemaBaslikMap.Has(h) ? t.vurgu : TemaSolukMap.Has(h) ? t.soluk : t.yazi))
                case "Slider":
                    try c.Opt("Background" t.arka)
                    ; zemin rengini yeniden sorsun (tema.ahk: WM_CTLCOLORSTATIC)
                    enAz := SendMessage(0x401, 0, 0, c)          ; TBM_GETRANGEMIN
                    SendMessage(0x407, 1, enAz, c)               ; TBM_SETRANGEMIN + yeniden çiz
                case "StatusBar":
                    SendMessage(0x2001, 0, t.sb = "" ? 0xFF000000 : HexBGR(t.sb), c)   ; SB_SETBKCOLOR
            }
        }
    }
    DllCall("RedrawWindow", "Ptr", pen.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x485)
    if DllCall("GetMenu", "Ptr", pen.Hwnd, "Ptr")
        DllCall("DrawMenuBar", "Ptr", pen.Hwnd)       ; menü çubuğu koyu / açık yeniden çizilsin
}

; ---------- 📱 ntfy konu listesi ----------
NtfyKapali() => "(bildirim kapalı)"
NtfyKonulari() => ["uykumodu1", "uykumodu2"]

NtfyListesiDoldur(secili) {
    cb := AyarK["U_Ntfy"]
    liste := [NtfyKapali()]
    for k in NtfyKonulari()
        liste.Push(k)
    if secili != "" {                          ; elle yazılmış farklı bir ad varsa onu da göster
        bulundu := false
        for k in liste
            if k = secili
                bulundu := true
        if !bulundu
            liste.Push(secili)
    }
    cb.Delete()
    cb.Add(liste)
    cb.Text := secili = "" ? NtfyKapali() : secili
}

; ---------- sekme görünümü (seçili sekme vurgu renginde) ----------
SekmeRenkle() {
    t := AktifTema()
    for i, c in [btnSekme1, btnSekme2, btnSekme3] {
        secili := (IsSet(AktifSekme) && AktifSekme = i)
        c.Opt("Background" (secili ? t.vurgu : t.kutu))
        c.SetFont("c" (secili ? (t.koyu ? "101010" : "FFFFFF") : t.yazi))
        c.Redraw()
    }
    btnYenilik.Opt("Background" t.kutu)
    btnYenilik.SetFont("c" t.vurgu)                   ; vurgu renginde yazı: düğme olduğu belli olsun
    btnYenilik.Redraw()
    if IsSet(btnGuncelle) {
        btnGuncelle.Opt("Background" (GuncellemeBekliyor() ? "2E7D32" : t.kutu))   ; yeni sürüm varsa yeşil
        btnGuncelle.SetFont("c" (GuncellemeBekliyor() ? "FFFFFF" : t.vurgu))
        btnGuncelle.Redraw()
    }
}

; ---------- 🆕 Yenilikler (güncelleme notları) ----------
; yenilikler.txt:   "# başlık" satırı = yeni bölüm (ör. tarih),  "- madde" satırları = yapılanlar
YeniliklerGoster() {
    dosya := A_ScriptDir "\yenilikler.txt"
    if !FileExist(dosya) {
        Bildir("Yenilikler", "Güncelleme notları bulunamadı:`n" dosya, "uyari")
        return
    }
    bolumler := [], baslik := "", maddeler := ""
    for satir in StrSplit(StrReplace(FileRead(dosya, "UTF-8"), "`r"), "`n") {
        satir := Trim(satir)
        if satir = "" || SubStr(satir, 1, 1) = ";"
            continue
        if SubStr(satir, 1, 1) = "#" {
            if baslik != ""
                bolumler.Push([baslik, RTrim(maddeler, "`n")])
            baslik := Trim(SubStr(satir, 2)), maddeler := ""
        } else
            maddeler .= "•  " RegExReplace(satir, "^[-•*]\s*") "`n"
    }
    if baslik != ""
        bolumler.Push([baslik, RTrim(maddeler, "`n")])
    YardimGoster("🆕  Yenilikler", bolumler)
}

; pencere / görev çubuğu simgesi
PencereSimgesi(pen) {
    ikon := A_ScriptDir "\kisayol.ico"
    if !FileExist(ikon)
        return
    try {
        buyuk := LoadPicture(ikon, "w32 h32 Icon1", &tip)
        kucuk := LoadPicture(ikon, "w16 h16 Icon1", &tip)
        SendMessage(0x80, 1, buyuk, pen)    ; WM_SETICON büyük
        SendMessage(0x80, 0, kucuk, pen)    ; WM_SETICON küçük
    }
}

; ============================================================
;  ADMIN › MESAJLARDAKİ LİNKLER  (http / https ile başlayanlar)
; ============================================================
LinkListesiDoldur() {
    global LinkSatirlar := []
    lv := AyarK["L_Liste"]
    lv.Opt("-Redraw")
    lv.Delete()
    farkli := Map(), mesajSay := 0, linkSay := 0, mailSay := 0
    for g in Gruplar {
        no := 0
        for o in g.ogeler {
            if o.sep
                continue
            no++
            pos := 1, buldu := false
            ; http/https linkleri ve mail adresleri (önce hangisi gelirse)
            while pos := RegExMatch(o.metin, "i)https?://[^\s`"'<>]+|[\w.+-]+@[\w-]+(?:\.[\w-]+)+", &m, pos) {
                url := RTrim(m[0], ".,;:!?)]}")
                pos += m.Len
                ya := YolAyir(o)
                tur := InStr(url, "://") ? "Link" : "Mail"
                if tur = "Link"
                    linkSay++
                else
                    mailSay++
                if tur != LinkFiltre                    ; sadece seçili görünümdekiler listelenir
                    continue
                lv.Add(, g.ad, ya[1], url)
                LinkSatirlar.Push({g: g, o: o, url: url})
                farkli[StrLower(url)] := true
                buldu := true
            }
            mesajSay += buldu
        }
    }
    lv.GetPos(, , &lw), LinkKolonlari(lv, lw)
    lv.Opt("+Redraw")
    ; sekme başlıkları + renkleri
    t := AktifTema(), S := AdminSag
    S["fLink"].Value := "Linkler  (" linkSay ")", S["fMail"].Value := "Mail adresleri  (" mailSay ")"
    for c, tt in Map(S["fLink"], "Link", S["fMail"], "Mail") {
        secili := (tt = LinkFiltre)
        c.Opt("Background" (secili ? t.vurgu : t.kutu))
        c.SetFont("c" (secili ? (t.koyu ? "101010" : "FFFFFF") : t.yazi))
        c.Redraw()
    }
    lv.ModifyCol(3, , LinkFiltre = "Link" ? "Link" : "Mail adresi")
    S["baslik"].Value := LinkFiltre = "Link" ? "🔁  Linki her yerde değiştir" : "🔁  Mail adresini her yerde değiştir"
    AyarK["L_Bilgi"].Value := farkli.Count " farklı adres  ·  " mesajSay " mesajda"
}

LinkSecili() {
    row := AyarK["L_Liste"].GetNext()
    if !row || row > LinkSatirlar.Length {
        SB.SetText("  Önce listeden bir link seç")
        return ""
    }
    return LinkSatirlar[row]
}

LinkAc() {
    if l := LinkSecili()
        try Run(l.url)
}

LinkKopyala() {
    if l := LinkSecili() {
        A_Clipboard := l.url
        SB.SetText("  Link panoya kopyalandı: " l.url)
    }
}

; Mesajlar sekmesine geç ve linkin olduğu mesajı seçip düzenlemeye aç
LinkMesajaGit() {
    l := LinkSecili()
    if !IsObject(l)
        return
    SekmeSec(1)
    KlasoreGit(l.g, OgeYolu(l.o), l.o)
    edMetin.Focus()
    p := InStr(edMetin.Value, l.url)
    if p
        SendMessage(0xB1, p - 1, p - 1 + StrLen(l.url), edMetin)    ; linki seçili göster
    SendMessage(0xB7, 0, 0, edMetin)
}

LinkSagTik() {
    if !IsObject(LinkSecili())
        return
    m := Menu()
    m.Add("Linki tarayıcıda aç", (*) => LinkAc())
    m.Add("Linki kopyala", (*) => LinkKopyala())
    m.Add()
    m.Add("Mesaja git / düzenle", (*) => LinkMesajaGit())
    m.Show()
}

; Eski linki bütün mesajlarda yenisiyle değiştirir (tek tuş)
LinkTopluDegistir() {
    eski := Trim(AyarK["L_Eski"].Value), yeni := Trim(AyarK["L_Yeni"].Value)
    if eski = "" {
        Bildir("Eski adres boş", "Önce listeden bir link / mail seç ya da Eski kutusuna yaz.", "uyari", "Değiştir")
        return
    }
    if yeni = "" || yeni == eski {
        Bildir("Yeni adres eksik", "Yeni kutusuna eskisinden farklı bir link / mail yaz.", "uyari", "Değiştir")
        return
    }
    mesajSay := 0, adet := 0, detay := []
    for g in Gruplar
        for o in g.ogeler
            if !o.sep && InStr(o.metin, eski, true) {
                StrReplace(o.metin, eski, , true, &n)
                adet += n, mesajSay++
                ya := YolAyir(o)
                detay.Push({kisayol: g.ad, klasor: ya[1], ad: ya[2] != "" ? ya[2] : Onizleme(o.metin), adet: n})
            }
    if !adet {
        Bildir("Bulunamadı", "Bu adres hiçbir mesajda geçmiyor:`n" eski, "bilgi", "Değiştir")
        return
    }
    if !LinkOnayGoster(eski, yeni, detay, mesajSay, adet)
        return
    GeriAlKaydet()
    for g in Gruplar
        for o in g.ogeler
            if !o.sep
                o.metin := StrReplace(o.metin, eski, yeni, true)
    KirliYap()
    DosyaKaydet()
    Log("BILGI", "Link değiştirildi: " eski " -> " yeni " (" adet " yer)")
    AyarK["L_Eski"].Value := yeni, AyarK["L_Yeni"].Value := ""
    LinkListesiDoldur()
    SB.SetText("  ✔ " mesajSay " mesajda " (InStr(eski, "@") && !InStr(eski, "://") ? "mail adresi" : "link") " güncellendi ve kaydedildi (Ctrl+Z ile geri alınabilir)")
}

; Linki değiştir onay penceresi: eski / yeni link ve etkilenecek mesajlar
LinkOnayGoster(eski, yeni, detay, mesajSay, adet) {
    t := AktifTema()
    sonuc := false
    tur := (InStr(eski, "@") && !InStr(eski, "://")) ? "Mail adresi" : "Link"
    og := Gui("+Owner" G.Hwnd " -MinimizeBox", tur " değiştir")
    og.SetFont("s10", "Segoe UI")
    og.MarginX := 20, og.MarginY := 16

    og.SetFont("s13 bold")
    baslik := og.Add("Text", "x20 y18 w620", tur " güncellenecek")
    og.SetFont("s10 norm")
    ozet := og.Add("Text", "x20 y+4 w620", mesajSay " mesajda toplam " adet " yerde değişiklik yapılacak.")

    ; eski / yeni kutuları
    og.SetFont("s8 bold")
    e1 := og.Add("Text", "x20 y+16 w620 h18", "  ESKİ")
    og.SetFont("s10 norm")
    e2 := og.Add("Edit", "x20 y+0 w620 h28 ReadOnly -E0x200 +Border", " " eski)
    og.SetFont("s14 bold")
    ok := og.Add("Text", "x20 y+4 w620 h24 Center", "↓")
    og.SetFont("s8 bold")
    y1 := og.Add("Text", "x20 y+2 w620 h18", "  YENİ")
    og.SetFont("s10 norm")
    y2 := og.Add("Edit", "x20 y+0 w620 h28 ReadOnly -E0x200 +Border", " " yeni)

    ; etkilenecek mesajlar
    og.SetFont("s10 bold")
    og.Add("Text", "x20 y+16 w620", "Etkilenecek mesajlar")
    og.SetFont("s10 norm")
    lv := og.Add("ListView", "x20 y+6 w620 h150 -Multi Grid NoSortHdr", ["Kısayol", "Klasör", "Mesaj"])
    for d in detay
        lv.Add(, d.kisayol, d.klasor, d.ad)
    lv.ModifyCol(1, 70), lv.ModifyCol(2, 140), lv.ModifyCol(3, 385)

    og.SetFont("s10 bold")
    bTamam := og.Add("Button", "x370 y+18 w150 h34 Default", "Değiştir")
    og.SetFont("s10 norm")
    bIptal := og.Add("Button", "x+10 w110 h34", "Vazgeç")
    bTamam.OnEvent("Click", Tamam)
    bIptal.OnEvent("Click", (*) => og.Destroy())
    og.OnEvent("Close", (*) => og.Destroy())
    og.OnEvent("Escape", (*) => og.Destroy())

    TemaUygula(og)
    PencereSimgesi(og)
    ; eski = kırmızımsı, yeni = yeşilimsi şerit (temadan bağımsız)
    e1.Opt("BackgroundF8D7DA"), e1.SetFont("cA12622")
    e2.Opt("BackgroundFDECEE"), e2.SetFont("c7A1E1A")
    y1.Opt("BackgroundD4EDDA"), y1.SetFont("c1E6B33")
    y2.Opt("BackgroundE9F7EC"), y2.SetFont("c14532D")
    baslik.SetFont("c" t.vurgu), ok.SetFont("c" t.soluk)

    hwnd := og.Hwnd
    G.Opt("+Disabled")
    EkrandaGoster(og, "w660")
    bTamam.Focus()
    WinWaitClose("ahk_id " hwnd)
    G.Opt("-Disabled")
    WinActivate("ahk_id " G.Hwnd)
    return sonuc

    Tamam(*) {
        sonuc := true
        og.Destroy()
    }
}

; Programın kendi tarzında bilgi / uyarı penceresi (Windows'un düz MsgBox'u yerine)
;   tur: "uyari" | "bilgi" | "hata" | "tamam"
Bildir(baslik, mesaj, tur := "bilgi", pencereAdi := "Kısayol Yöneticisi") {
    static turler := Map("uyari", ["⚠", "E65100"], "bilgi", ["ℹ", "1565C0"], "hata", ["✖", "C62828"], "tamam", ["✔", "2E7D32"])
    simge := turler.Has(tur) ? turler[tur] : turler["bilgi"]
    sahip := (IsSet(G) && IsObject(G) && WinExist("ahk_id " G.Hwnd)) ? G : ""
    bg := Gui((sahip ? "+Owner" sahip.Hwnd " " : "") "-MinimizeBox +AlwaysOnTop", pencereAdi)
    bg.SetFont("s10", "Segoe UI")
    serit := bg.Add("Text", "x0 y0 w6 h150")                       ; solda renkli şerit
    bg.SetFont("s26 bold")
    ikon := bg.Add("Text", "x26 y22 w48 h48 Center", simge[1])
    bg.SetFont("s13 bold")
    bas := bg.Add("Text", "x84 y22 w360", baslik)
    bg.SetFont("s10 norm")
    yazi := bg.Add("Text", "x84 y+6 w360", mesaj)
    yazi.GetPos(, &yy, , &yh)
    by := Max(yy + yh + 22, 96)
    bg.SetFont("s10 bold")
    bt := bg.Add("Button", "x334 y" by " w110 h32 Default", "Tamam")
    bg.SetFont("s10 norm")
    bt.OnEvent("Click", (*) => bg.Destroy())
    bg.OnEvent("Close", (*) => bg.Destroy())
    bg.OnEvent("Escape", (*) => bg.Destroy())
    TemaUygula(bg)
    PencereSimgesi(bg)
    serit.Move(, , , by + 50)
    serit.Opt("Background" simge[2])
    ikon.SetFont("c" simge[2])
    hwnd := bg.Hwnd
    if sahip
        sahip.Opt("+Disabled")
    EkrandaGoster(bg, "w464 h" by + 50)
    bt.Focus()
    WinWaitClose("ahk_id " hwnd)
    if sahip {
        sahip.Opt("-Disabled")
        WinActivate("ahk_id " sahip.Hwnd)
    }
}

AdminGorunur(h) {
    if AdminSag.Has("kilit") && h = AdminSag["kilit"].Hwnd     ; "Kilitle" düğmesi artık yok (panel hep açık)
        return false
    if UykuAyarHwnd.Has(h)
        return UykuAyarAcik && !(IsSet(UykuOcrHwnd) && UykuOcrHwnd.Has(h) && !(AYAR.UykuYontem = "ocr" && UykuLcSecili()))
            && !(IsSet(UykuNtfyHwnd) && UykuNtfyHwnd.Has(h) && AyarK["U_NtfyAktif"].Value != 1)
            && !(IsSet(UykuPayHwnd) && UykuPayHwnd.Has(h) && !UykuPaySecili())
            && !(IsSet(UykuLcHwnd) && UykuLcHwnd.Has(h) && !UykuLcSecili())
    if BtkHwnd.Has(h)
        return AdminSorgu = 1 && SonucAlaniGorunur(BtkK, BtkResimDosya, h)
    if GuvHwnd.Has(h)
        return AdminSorgu = 2 && SonucAlaniGorunur(GuvK, GuvResimDosya, h)
    return true
}

; sonuç alanı: sorgu yapılmadıysa "Sorgu sonucu burada görünecek" yazısı, yapıldıysa resim
SonucAlaniGorunur(K, dosya, h) {
    sonucVar := dosya != "" && FileExist(dosya)
    if h = K["resim2"].Hwnd
        return sonucVar
    if h = K["bos"].Hwnd
        return !sonucVar
    return true
}

; ---------- bütün kısayolları kapat / aç (hemen uygulanır) ----------
; Ayarlar › "Üye adı kodunu (%isim%) kullanma"
;   işaretlenince : mesajlardaki %isim% kodları silinir (Bey / Hanım kalır), eski hâli isim_yedek.txt'ye yazılır
;   kaldırılınca  : silinen kodlar isim_yedek.txt'den otomatik geri yüklenir
IsimKoduAyari(kapat) {
    if kapat {
        kayit := "", sayi := 0
        for gr in Gruplar
            for o in gr.ogeler
                if !o.sep && IsimKoduVar(o.metin) {
                    yeni := IsimKoduKaldir(o.metin)
                    kayit .= IsimKacis(gr.ad) "`t" IsimKacis(o.metin) "`t" IsimKacis(yeni) "`n"
                    o.metin := yeni, sayi++
                }
        if sayi {
            try FileAppend(kayit, IsimYedekDosyasi(), "UTF-8")
            catch as e {
                Log("HATA", "isim_yedek.txt yazılamadı: " e.Message)
            }
            DosyaKaydet()
            try GrupListesiDoldurKoru(SeciliGrup)
        }
        AYAR.UyeAdi := false
        AyarYaz("UyeAdiOtomatik", 0)
        Log("BILGI", "%isim% / %hitap% kodları kapatıldı (" sayi " mesajdan çıkarıldı)")
        SB.SetText("  %isim% ve %hitap% kapatıldı" (sayi ? " — " sayi " mesajdan çıkarıldı, kutuyu geri alınca eski hâline döner" : ""))
    } else {
        geri := 0
        if FileExist(IsimYedekDosyasi()) {
            for satir in StrSplit(FileRead(IsimYedekDosyasi(), "UTF-8"), "`n", "`r") {
                p := StrSplit(satir, "`t")
                if p.Length < 3
                    continue
                grAd := IsimKacisCoz(p[1]), eski := IsimKacisCoz(p[2]), yeni := IsimKacisCoz(p[3])
                for gr in Gruplar
                    if gr.ad == grAd
                        for o in gr.ogeler
                            if !o.sep && o.metin == yeni {
                                o.metin := eski, geri++
                                break
                            }
            }
            if geri {
                DosyaKaydet()
                try GrupListesiDoldurKoru(SeciliGrup)
            }
            try FileDelete(IsimYedekDosyasi())
        }
        AYAR.UyeAdi := true
        AyarYaz("UyeAdiOtomatik", 1)
        Log("BILGI", "%isim% / %hitap% kodları yeniden açıldı (" geri " mesaj eski hâline döndü)")
        SB.SetText("  %isim% ve %hitap% yeniden açık" (geri ? " — " geri " mesaj eski hâline döndü" : ""))
    }
}

KisayollariKapat(kapat) {
    AYAR.KisayolKapali := kapat
    AyarYaz("KisayollarKapali", kapat ? 1 : 0)
    KisayollariKaydet()
    try AgacDoldur()
    Log("BILGI", kapat ? "Bütün kısayollar devre dışı bırakıldı" : "Kısayollar yeniden açıldı")
    SB.SetText(kapat ? "  ⛔ Bütün kısayollar devre dışı — Win+A … çalışmaz" : "  ✔ Kısayollar yeniden çalışıyor")
}

; ---------- ayraç kalınlığı (kısayol menüsündeki çizgi) ----------
AyracKalinliklari() => [["İnce  (1 px)", 1], ["Orta  (2 px)", 2], ["Kalın  (4 px)", 4], ["Çok kalın  (6 px)", 6], ["En kalın  (9 px)", 9]]

AyracKalinlikSec(k) {
    AYAR.AyracKalin := k
    AyarYaz("AyracKalinlik", k)
    AyracOrnekGuncelle()
    SB.SetText("  Ayraç kalınlığı: " k " px  —  bir kısayol menüsü açınca görürsün")
}

AyracOrnekGuncelle() {
    try {
        AyarK["AyracOrnek"].Move(, AyarK["AyracOrta"] - AYAR.AyracKalin // 2, , AYAR.AyracKalin)
        AyarK["AyracOrnek"].Redraw()
    }
}

; ---------- Admin sağ sütun: BTK | Güvenli İnternet sekmeleri ----------
AdminSorguSec(i, *) {
    global AdminSorgu := i
    t := AktifTema()
    for j, c in AdminSorguSekme {
        secili := (j = i)
        c.Opt("Background" (secili ? t.vurgu : t.kutu))
        c.SetFont("c" (secili ? (t.koyu ? "101010" : "FFFFFF") : t.yazi))
        c.Redraw()
    }
    if !IsSet(AktifSekme) || AktifSekme != 3
        return
    for hwnd in BtkHwnd
        try GuiCtrlFromHwnd(hwnd).Visible := AdminGorunur(hwnd)
    for hwnd in GuvHwnd
        try GuiCtrlFromHwnd(hwnd).Visible := AdminGorunur(hwnd)
    DllCall("RedrawWindow", "Ptr", G.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x485)
    ; güvenlik kodu, panel ekrana çizildikten SONRA arka planda alınır (panel donmasın)
    SetTimer(i = 1 ? BtkHazirla : GuvHazirla, -60)
}

; ---------- ⚙ Uyku modu ayarlarını aç / kapat ----------
UykuAyarlariAcKapa(acik?) {
    global UykuAyarAcik, AktifSekme
    UykuAyarAcik := IsSet(acik) ? acik : !UykuAyarAcik
    gorunur := UykuAyarAcik && IsSet(AktifSekme) && AktifSekme = 3
    for hwnd in UykuAyarHwnd
        try GuiCtrlFromHwnd(hwnd).Visible := gorunur
    UykuGb.Move(, , , UykuGbBoy[UykuAyarAcik ? 2 : 1])
    UykuAyarBtn.Text := UykuAyarAcik ? "   ▾    Ayarları gizle" : "   ▸    Ayarları göster"
    UykuOcrDuzenle()
    DllCall("RedrawWindow", "Ptr", G.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x485)
}

; "Okunacak alan" (konum) bölümü sadece Ekran okuma (OCR) seçiliyken görünür;
; "Sayfadan oku" seçiliyken gizlenir, altındaki bölümler yukarı kayar
; Aynı şekilde telefon bildiriminin konu / test ayarları sadece kutu işaretliyken görünür.
UykuOcrDuzenle() {
    if !IsSet(UykuOcrHwnd) || !IsSet(UykuAltKontrol) || !IsSet(UykuNtfyHwnd)
        return
    lc := UykuLcSecili()
    ocr := lc && AYAR.UykuYontem = "ocr"
    ntfy := AyarK["U_NtfyAktif"].Value = 1
    sekmede := UykuAyarAcik && IsSet(AktifSekme) && AktifSekme = 3
    for hwnd in UykuOcrHwnd
        try GuiCtrlFromHwnd(hwnd).Visible := sekmede && ocr
    for hwnd in UykuNtfyHwnd
        try GuiCtrlFromHwnd(hwnd).Visible := sekmede && ntfy
    for hwnd in UykuLcHwnd
        try GuiCtrlFromHwnd(hwnd).Visible := sekmede && lc
    pay := IsSet(UykuPayHwnd) && UykuPaySecili()
    if IsSet(UykuPayHwnd)
        for hwnd in UykuPayHwnd
            try GuiCtrlFromHwnd(hwnd).Visible := sekmede && pay
    kayLc := lc ? 0 : UykuLcBoy
    for o in UykuOrtaKontrol
        try o[1].Move(, o[2] - kayLc)
    kay := (ocr ? 0 : UykuOcrBoy) + kayLc
    kay2 := ntfy ? 0 : UykuNtfyBoy
    kay3 := pay || !IsSet(UykuPayBoy) ? 0 : UykuPayBoy
    for o in UykuAltKontrol
        try o[1].Move(, o[2] - kay - (o[3] ? kay2 : 0) - (o[4] ? kay3 : 0))
    if UykuAyarAcik
        UykuGb.Move(, , , UykuGbBoy[2] - kay - kay2 - kay3)
}

; Araçlar › Win+G'yi düzelt
WinGDuzelt() {
    try {
        WinGEngelle(true)
        Bildir("Win+G düzeltildi", "Windows'un oyun çubuğu artık Win+G ile açılmayacak, Win+G senin kısayolun olarak çalışacak.`n`nGörev çubuğu bir an kaybolup geri geldiyse bu normal.", "tamam", "Win+G")
    } catch as e
        Bildir("Düzeltilemedi", "Ayar yazılamadı: " e.Message, "hata", "Win+G")
}

; ---------- ⓘ Uyku modu nasıl çalışır? ----------
UykuYardim() {
    if UykuSadecePay() {
        YardimGoster("😴  Uyku modu nasıl çalışır?  (Sadece PayPanel)", [
            ["Ne işe yarar?", "LiveChat kullanmayanlar içindir. Gece vardiyasında uyuyakalırsan, PayPanel'e yeni yatırım ya da çekim talebi düştüğünde seni uyandırır. LiveChat'e hiç bakılmaz, açık olması da gerekmez."]
            , ["1.  İzler", "PayPanel'de seçtiğin alan belirlediğin aralıkla (ör. her 10 saniyede bir) ekrandan okunur (OCR). Sonraki okumaya kaç saniye kaldığını panelde görürsün."]
            , ["2.  Alarm çalar", "Alanda yeni bir «yatırım» ya da «çekim» talebi görününce alarm penceresi açılır ve seçtiğin ses çalar. Program her talebi (üye adı + açılış saati) hatırlar, aynı talep için tekrar çalmaz. «Telefona bildirim gönder» açıksa her yeni talepte telefonuna da bildirim gider."]
            , ["3.  Susturursun", "DEVAM ET (Enter): alarm susar, uyku modu açık kalır; yeni talep gelince yine çalar.`nDURDUR (Esc): alarm susar ve uyku modu kapanır."]
            , ["İlk kurulum", "•  Python, Python paketleri (pillow, pytesseract) ve Tesseract-OCR gerekir; eksik varsa «Kontrol et» söyler.`n•  «▶ Uyku modunu başlat»a basınca PayPanel'de taleplerin göründüğü alanı seç. Ekran düzenin aynıysa sonraki sefer «Eskisini kullan» ile geçebilirsin.`n•  Alarm sesini «▶ Dene» ile dinle."]
            , ["Dikkat", "•  PayPanel ekranda açık ve görünür kalmalı: seçtiğin alanın üstünü başka pencere kapatırsa ya da başka sekmeye geçersen talep görülemez ve alarm çalmaz.`n•  Ekran kilitlenmemeli / kapanmamalı, bilgisayar uykuya geçmemeli."]])
        return
    }
    ; anlatım, seçili okuma yöntemine göre (Sayfadan oku / Ekran okuma)
    ocr := AYAR.UykuYontem = "ocr"
    ortak1 := ["Ne işe yarar?", "Gece vardiyasında sohbet gelmezken uyuyakalırsan, yeni sohbet geldiği anda seni uyandırır."]
    alarm := ["2.  Alarm çalar", "Parantezdeki sayı 0'dan büyük olunca, yani «My chats (1)» gibi, ekranda kırmızı «YENİ SOHBET!» penceresi açılır ve seçtiğin alarm sesi çalar. «Telefona bildirim gönder» açıksa telefonuna da 30 saniyede bir bildirim gider."]
    payBolum := ["PayPanel (isteğe bağlı)", "«Ne izlensin»de «LiveChat + PayPanel» seçiliyse, süre her bittiğinde LiveChat ile birlikte PayPanel'de seçtiğin alan da ekrandan okunur (OCR). Orada yeni bir «yatırım» ya da «çekim» talebi görünürse alarm çalar. Program her talebi (üye adı + açılış saati) hatırlar: sekme değiştirip dönünce aynı talepler için tekrar çalmaz, sadece yeni talep gelince çalar. Aynı üye sonra yeniden gelirse açılış saati farklı olduğu için yine çalar. PayPanel'i okumak için Tesseract-OCR kurulu olmalı (okuma yöntemi «Sayfadan oku» olsa bile). LiveChat kullanmıyorsan «Sadece PayPanel»i seç."]
    sustur := ["3.  Susturursun", "DEVAM ET (Enter): alarm susar, uyku modu açık kalır. Sohbetin varken yeni sohbetler gelse de çalmaz; bütün sohbetler bitip (My chats (0)) yeni sohbet gelince yine çalar.`nDURDUR (Esc): alarm susar ve uyku modu kapanır; tekrar izletmek için «▶ Uyku modunu başlat»a bas."]
    if !ocr {
        bolumler := [ortak1
            , ["Seçili yöntem:  Sayfadan oku", "LiveChat'teki «My chats (0)» yazısını doğrudan sayfadan alır; ekran görüntüsü almaz, ek program (OCR) gerekmez. Okunacak alan (konum) ayarı gerekmez; daha önce ayarlandıysa, sayfadan okunamayan anlarda yedek olarak kullanılır."]
            , ["1.  İzler", "Program «My chats» sayısını seçtiğin aralıkla (ör. her 3 saniyede bir) sayfadan okur. Sonraki okumaya kaç saniye kaldığını panelde görürsün."]
            , alarm, sustur, payBolum
            , ["Başlatırken", "PayPanel de izleniyorsa, «▶ Uyku modunu başlat»a basınca PayPanel'de taleplerin göründüğü alanı seçmen istenir. Ekran düzenin aynıysa «Eskisini kullan» ile geçebilirsin."]
            , ["İlk kurulum", "•  LiveChat açıkken «Sayfayı test et»e bas: «My chats (0)» gibi bir sonuç çıkıyorsa hazırsın.`n•  Alarm sesini ve bilgisayar sesini seç, «▶ Dene» ile gerçekte nasıl çalacağını dinle.`n•  Telefon için: ntfy uygulamasını kur, kendi konu adına (ör. uykumodu1) abone ol, «Test gönder» ile dene."]
            , ["Dikkat", "•  LiveChat sekmesi kendi penceresinde SEÇİLİ olmalı (başka sekmeye geçme), pencere simge durumuna küçültülmemeli. Başka pencerelerin arkasında kalması sorun değil.`n•  Bilgisayarı uykuya alma.`n•  Bazı bilgisayarlarda sayfadan okuma çalışmayabilir; o zaman «Nasıl okusun»dan «Ekran okuma (OCR)»u seç."]]
    } else {
        bolumler := [ortak1
            , ["Seçili yöntem:  Ekran okuma (OCR)", "Ekranda seçtiğin alanın görüntüsünü alıp içindeki «My chats (0)» yazısını okur. Sayfadan okumanın çalışmadığı bilgisayarlar içindir. Tesseract-OCR ve Python paketleri (pillow, pytesseract) gerekir; eksik varsa «Kontrol et» söyler."]
            , ["1.  İzler", "Program seçtiğin alanı belirlediğin aralıkla (ör. her 3 saniyede bir) okur. Sonraki okumaya kaç saniye kaldığını panelde görürsün."]
            , alarm, sustur, payBolum
            , ["Başlatırken", "«▶ Uyku modunu başlat»a basınca önce LiveChat'teki «My chats» yazısının çevresini seçmen istenir; PayPanel de izleniyorsa ardından PayPanel alanını seçersin. Ekran düzenin aynıysa «Eskisini kullan» ile geçebilirsin."]
            , ["İlk kurulum", "•  «Ekrandan seç»e bas, fareyle «My chats» yazısının çevresini çiz.`n•  «Şimdi oku»ya bas: «Son okuma»da «My chats (0)» yazıyorsa alan doğrudur.`n•  Alarm sesini ve bilgisayar sesini seç, «▶ Dene» ile dinle.`n•  Telefon için: ntfy uygulamasını kur, kendi konu adına abone ol, «Test gönder» ile dene."]
            , ["Dikkat", "•  «My chats» yazısının üstünü başka pencere kapatmamalı, ekran kilitlenmemeli / kapanmamalı.`n•  Ekran düzenin ya da pencerenin yeri değişirse alanı yeniden seç (uyku modunu her başlattığında da sorulur).`n•  Bilgisayarı uykuya alma."]]
    }
    YardimGoster("😴  Uyku modu nasıl çalışır?  (" (ocr ? "Ekran okuma" : "Sayfadan oku") ")", bolumler)
}

; ---------- 🔧 Uyku modu gereksinim kontrolü ----------
; Uyku modu Python + Pillow + pytesseract + Tesseract-OCR ister. Başka bilgisayarda
; "başlıyor"da kalıp kapanıyorsa sebebi genelde bunlardan biridir.
UykuBaslamaKontrol() {
    if AYAR.Uyku && !UykuCalisiyor() {
        Log("UYARI", "Uyku modu başlatıldı ama çalışmıyor — gereksinimler kontrol ediliyor")
        eski := IniRead(AYAR_DOSYASI, "Ayar", "PythonYolu", "")
        IniDelete(AYAR_DOSYASI, "Ayar", "PythonYolu")          ; yeniden ara
        bulunan := UykuPythonBul()
        if bulunan[1] != "" && bulunan[1] != eski {
            ; paketlerin kurulu olduğu doğru Python bulundu -> onunla yeniden başlat
            Log("BILGI", "Uyku modu için doğru Python bulundu: " bulunan[1])
            TrayTip("Paketlerin kurulu olduğu Python bulundu, uyku modu yeniden başlatılıyor.", "Uyku modu")
            UykuBaslat()
            return
        }
        UykuGereksinimKontrol(true, bulunan[2])
    } else if AYAR.Uyku && UykuSadecePay() && IsObject(d := UykuPayDurumOku()) && d.durum = "kurulum" {
        ; sadece PayPanel izlenecekti ama ekran okuma (OCR) kurulu değil: açık görünüp sessiz kalmasın
        Log("UYARI", "Uyku modu durduruldu: " d.mesaj)
        UykuDurdur()
        AYAR.Uyku := false
        AyarYaz("UykuModu", 0)
        UykuDurumYaz()
        UykuGereksinimKontrol(true)
    }
}

; bilgisayardaki Python'lar (önce kaydedilen, sonra bilinen klasörler, sonra PATH)
UykuPythonAdaylari() {
    a := []
    kayitli := IniRead(AYAR_DOSYASI, "Ayar", "PythonYolu", "")
    if kayitli != "" && FileExist(kayitli)
        a.Push(kayitli)
    for d in [EnvGet("LOCALAPPDATA") "\Programs\Python", "C:\Program Files", "C:\Program Files (x86)", "C:"]
        Loop Files d "\Python3*", "D"
            if FileExist(A_LoopFileFullPath "\pythonw.exe")
                a.Push(A_LoopFileFullPath "\pythonw.exe")
    for x in ["pythonw.exe", "pyw.exe", "python.exe", "py.exe"]
        a.Push(x)
    return a
}

; her Python'u --kontrol ile dener; Pillow + pytesseract kurulu olanı bulup kaydeder
; dönüş: [bulunan exe ya da "", rapor için kontrol.json içeriği]
UykuPythonBul() {
    f := UYKU_KLASORU "\kontrol.json", ilk := "", ilkExe := "", denenen := Map()
    for aday in UykuPythonAdaylari() {
        if denenen.Has(StrLower(aday))
            continue
        denenen[StrLower(aday)] := true
        try FileDelete(f)
        try Run('"' aday '" "' UykuBetigi() '" --kontrol', UYKU_KLASORU, "Hide", &pid)
        catch
            continue
        ProcessWaitClose(pid, 25)
        if !FileExist(f)
            continue
        js := DosyaOku(f)
        if ilk = ""
            ilk := js
        exe := RegExMatch(js, '"exe"\s*:\s*"((?:[^"\\]|\\.)*)"', &m) ? JsonCoz(m[1]) : aday
        w := RegExReplace(exe, "i)python\.exe$", "pythonw.exe")
        if FileExist(w)
            exe := w
        if ilkExe = ""
            ilkExe := exe
        ; ekran okuma (OCR) gerekliyse paketlerin kurulu olduğu Python aranır; sayfadan okumada herhangi bir Python yeter
        if !UykuOcrGerek() || (InStr(js, '"pillow": true') && InStr(js, '"pytesseract": true')) {
            IniWrite(exe, AYAR_DOSYASI, "Ayar", "PythonYolu")
            return [exe, js]
        }
    }
    if ilkExe != ""                                   ; OCR paketleri hiçbirinde yok: yine de çalışan Python'u kullan (alarm çalışsın)
        IniWrite(ilkExe, AYAR_DOSYASI, "Ayar", "PythonYolu")
    return [ilkExe, ilk]
}

UykuGereksinimKontrol(otomatik := false, hazir := "") {
    try SB.SetText("  🔧 Uyku modu gereksinimleri kontrol ediliyor…")
    if hazir = "" {
        bulunan := UykuPythonBul()
        hazir := bulunan[2]
    }
    s := hazir
    Oku(k) => RegExMatch(s, '"' k '"\s*:\s*("((?:[^"\\]|\\.)*)"|true|false)', &m) ? (m[2] != "" ? JsonCoz(m[2]) : m[1]) : ""
    python := Oku("python"), pexe := Oku("exe")
    pil := Oku("pillow") = "true", pyt := Oku("pytesseract") = "true"
    tes := Oku("tesseract"), tur := Oku("tur") = "true"
    sadecePay := UykuSadecePay()
    ocr := UykuOcrGerek()                             ; OCR parçaları ekran okuma seçiliyse ya da sadece PayPanel izleniyorsa zorunlu
    ocrTamam := pil && pyt && tes != ""
    eksik := s = "" || (ocr && !ocrTamam)

    b := []
    if otomatik
        b.Push(["Uyku modu başlayamadı", "Aşağıda eksik olan parça işaretli. Eksikleri kurup programı yeniden başlatınca Uyku modu çalışır."])
    b.Push([(s != "" ? "✔  Python " python : "✖  Python bulunamadı")
        , s != "" ? "Kurulu: " pexe
        : "python.org/downloads adresinden Python 3'ü indir. Kurulumun ilk ekranında «Add python.exe to PATH» kutusunu MUTLAKA işaretle. (Microsoft Store'daki sahte «python» kısayolu işe yaramaz.)"])
    b.Push(["Okuma yöntemi:  " (sadecePay ? "Sadece PayPanel, ekran okuma (OCR)" : ocr ? "Ekran okuma (OCR)" : "Sayfadan oku")
        , ocr ? "Aşağıdaki OCR parçalarının hepsi gerekli." : "Sadece Python gerekli. Aşağıdaki OCR parçaları yalnızca «Ekran okuma (OCR)» seçersen gerekir."])
    if s != "" {
        b.Push([(pil && pyt ? "✔  Python paketleri (Pillow, pytesseract)" : (ocr ? "✖" : "–") "  Python paketleri eksik" (ocr ? "" : "  (OCR için)"))
            , pil && pyt ? "Kurulu." : "Komut İstemi'ni (cmd) aç ve şunu yaz:   pip install pillow pytesseract"])
        b.Push([(tes != "" ? "✔  Tesseract-OCR" : (ocr ? "✖" : "–") "  Tesseract-OCR bulunamadı" (ocr ? "" : "  (OCR için)"))
            , tes != "" ? tes
            : "kurulum klasöründeki KURULUM.bat'ı çalıştır ya da «UB Mannheim Tesseract» kurulum dosyasını indir (github.com/UB-Mannheim/tesseract/wiki) ve varsayılan klasöre kur:  C:\Program Files\Tesseract-OCR"])
        if tes != ""
            b.Push([(tur ? "✔  Türkçe dil paketi" : "⚠  Türkçe dil paketi yok (zorunlu değil)")
                , tur ? "Kurulu." : (sadecePay ? "Yoksa İngilizce okur; PayPanel'deki Türkçe yazılar için kurman iyi olur." : "Yoksa İngilizce okur, «My chats» için yeterli.") " İstersen Tesseract kurulumunda «Additional language data › Turkish» seç."])
    }
    if !eksik
        b.Push(["Her şey hazır", ocr ? "Uyku modu bu bilgisayarda ekran okuma ile çalışabilir. Sorun varsa Ayarlar'dan okunacak alanı kontrol et."
                                     : "Uyku modu bu bilgisayarda çalışabilir. LiveChat açıkken «Sayfayı test et» ile dene."])
    YardimGoster(eksik ? "🔧  Uyku modu için eksik parçalar var" : "🔧  Uyku modu gereksinimleri", b)

    ; Python var ama paketler eksikse: kurmayı teklif et
    if ocr && s != "" && (!pil || !pyt) {
        konsol := RegExReplace(pexe, "i)pythonw\.exe$", "python.exe")
        if MsgBox("Eksik Python paketleri (Pillow, pytesseract) şimdi kurulsun mu?`n`nBir komut penceresi açılıp kurulum yapılacak.", "Uyku modu", "YesNo Iconi") = "Yes"
            Run(A_ComSpec ' /k ""' konsol '" -m pip install pillow pytesseract"')
    }
    try SB.SetText(eksik ? "  ✖ Uyku modu için eksik parçalar var" : "  ✔ Uyku modu gereksinimleri tamam")
    Log(eksik ? "UYARI" : "BILGI", "Uyku gereksinimleri: python=" (s != "" ? python : "yok") " pillow=" pil " pytesseract=" pyt " tesseract=" (tes != "" ? "var" : "yok") " tur=" tur)
}

; ---------- ⓘ Telefona bildir (ntfy) nasıl çalışır? ----------
NtfyYardim() {
    bolumler := [
        ["Ne işe yarar?", "Alarm çaldığında telefonuna da bildirim gelir. Bilgisayardan uzaktaysan ya da bilgisayarın sesini duymazsan telefonun seni uyandırır."],
        ["1.  Uygulamayı kur", "App Store'dan (iPhone) ya da Google Play'den (Android) «ntfy» uygulamasını indir. Ücretsizdir, üyelik gerekmez."],
        ["2.  Konuya abone ol", "Uygulamada «+» düğmesine bas ve konu adını buradakiyle aynı yaz (ör. uykumodu1). Sunucu ntfy.sh olarak kalsın."],
        ["3.  Burada seç", "«Konu adı» kutusundan aynı adı seç ya da yaz, sonra «Telefona bildirim gönder» kutusunu işaretle."],
        ["4.  Dene", "«Test gönder»e bas. Birkaç saniye içinde telefonuna bildirim gelmeli."],
        ["Bilmen gerekenler", "•  Alarm susturulana kadar 30 saniyede bir bildirim gider.`n•  Konu adını bilen herkes o bildirimleri görebilir, o konuya bildirim de gönderebilir. Programı kullanan herkes kendi konusunu seçsin (uykumodu1, uykumodu2 …).`n•  iPhone'da bildirimin sesli gelmesi için Ayarlar › Bildirimler › ntfy izinleri açık olmalı. Odak / Rahatsız Etme modu açıksa bildirim sessiz gelebilir.`n•  Bildirim gitmesi için bilgisayarda internet olmalı."]
    ]
    YardimGoster("📱  Telefona bildirim nasıl çalışır?", bolumler)
}

; başlık + bölümlerden oluşan yardım penceresi (bolumler: [[başlık, yazı], ...])
YardimGoster(baslik, bolumler) {
    sahip := (IsSet(G) && IsObject(G) && WinExist("ahk_id " G.Hwnd)) ? G : ""
    yg := Gui((sahip ? "+Owner" sahip.Hwnd " " : "") "-MinimizeBox", RegExReplace(baslik, "^\S+\s+"))
    yg.SetFont("s10", "Segoe UI")
    serit := yg.Add("Text", "x0 y0 w6 h100")
    yg.SetFont("s15 bold c1565C0")
    TemaBaslik(yg.Add("Text", "x28 y18 w540", baslik))
    yg.SetFont("s10 norm cDefault")
    for i, b in bolumler {
        yg.SetFont("s10 bold c1565C0")
        TemaBaslik(yg.Add("Text", "x28 y+" (i = 1 ? 14 : 16) " w540", b[1]))
        yg.SetFont("s10 norm cDefault")
        yg.Add("Text", "x28 y+4 w540", b[2])
    }
    yg.SetFont("s10 bold")
    bt := yg.Add("Button", "x458 y+20 w110 h32 Default", "Anladım")
    yg.SetFont("s10 norm")
    bt.GetPos(, &by)
    bt.OnEvent("Click", (*) => yg.Destroy())
    yg.OnEvent("Close", (*) => yg.Destroy())
    yg.OnEvent("Escape", (*) => yg.Destroy())
    TemaUygula(yg)
    PencereSimgesi(yg)
    serit.Move(, , , by + 60)
    serit.Opt("Background" AktifTema().vurgu)
    EkrandaGoster(yg, "w596 h" by + 50)
    bt.Focus()
}

; ---------- alarm sesleri (uyku\alarm_*.wav) ----------
AlarmSesleri() => [["İlk zil  (bip bip - varsayılan)", "bip"], ["Yumuşak zil  (yavaşça artar)", "alarm_yumusak.wav"], ["Melodi  (yavaşça artar)", "alarm_melodi.wav"], ["Çalar saat bip  (yavaşça artar)", "alarm_klasik.wav"], ["Siren  (çok sert!)", "alarm_siren.wav"]]
SesSeviyeleri() => [["Dokunma (olduğu gibi)", 0], ["Kısıksa %40'a aç", 40], ["Kısıksa %60'a aç", 60], ["Kısıksa %80'e aç", 80]]

AlarmSesiDene() {
    global DeneEskiSes
    if !AyarK["U_Ses"].Value
        return
    SesDurdur()
    secim := AlarmSesleri()[AyarK["U_Ses"].Value]
    dosya := UYKU_KLASORU "\" secim[2]
    if secim[2] != "bip" && !FileExist(dosya) {
        Bildir("Ses dosyası yok", "Bulunamadı:`n" dosya, "hata", "Alarm sesi")
        return
    }
    ; "Bilgisayar sesi" seçimini uygula (alarmda olacağı gibi), deneme bitince eski sese dön
    seviye := AyarK["U_Seviye"].Value ? SesSeviyeleri()[AyarK["U_Seviye"].Value][2] : 0
    bilgi := ""
    if seviye {
        try {
            DeneEskiSes := [SoundGetVolume(), SoundGetMute()]
            SoundSetMute(false)
            if DeneEskiSes[1] < seviye
                SoundSetVolume(seviye)
            bilgi := "   •   bilgisayar sesi %" Round(Max(seviye, DeneEskiSes[1]))
        }
    } else
        try bilgi := "   •   bilgisayar sesi %" Round(SoundGetVolume()) " (dokunulmadı)"
    SB.SetText("  ▶ Çalınıyor: " secim[1] bilgi "   (durdurmak için ■ Dur)")
    if secim[2] = "bip" {                               ; ilk zil: bip bip
        loop 3 {
            SoundBeep(1800, 250)
            SoundBeep(900, 250)
        }
        SesDurdur()
        return
    }
    try SoundPlay(dosya)
    sure := Max(1000, Round((FileGetSize(dosya) - 44) / 88.2))   ; 44.1 kHz 16 bit mono -> ms
    SetTimer(SesDurdur, -(sure + 300))
}

SesDurdur() {
    global DeneEskiSes
    SetTimer(SesDurdur, 0)
    try SoundPlay(A_ScriptDir "\__yok__.wav")     ; çalan sesi durdurmanın yolu: olmayan dosyayı çal
    if IsSet(DeneEskiSes) && DeneEskiSes {
        try {
            SoundSetVolume(DeneEskiSes[1])
            SoundSetMute(DeneEskiSes[2])
        }
        DeneEskiSes := ""
        SB.SetText("  ■ Deneme bitti, bilgisayar sesi eski hâline döndü")
    }
}
