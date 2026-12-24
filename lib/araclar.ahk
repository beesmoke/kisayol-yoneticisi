; ============================================================
;  araclar.ahk  -  📦 Mesaj paketi (paylaşma)
; ============================================================

; ------------------------------------------------------------
;  📦 MESAJ PAKETİ  (.kpaket = mesajlar.txt biçimi + başlık)
; ------------------------------------------------------------
PaketOlustur(*) {
    t := AktifTema()
    sonuc := false
    og := Gui("+Owner" G.Hwnd " -MinimizeBox", "Mesaj paketi oluştur")
    og.SetFont("s10", "Segoe UI")
    og.SetFont("s13 bold")
    baslik := og.Add("Text", "x20 y18 w560", "📦  Mesaj paketi oluştur")
    og.SetFont("s10 norm")
    og.Add("Text", "x20 y+6 w560", "Seçtiğin kısayollardaki mesajlar tek bir dosyaya kaydedilir. Bu dosyayı arkadaşına gönder, o da Dosya › Mesaj paketi yükle ile kendi programına alsın.")
    og.SetFont("s10 bold")
    og.Add("Text", "x20 y+14 w560", "Pakete girecek kısayollar")
    og.SetFont("s10 norm")
    lv := og.Add("ListView", "x20 y+6 w560 h220 Checked -Multi Grid NoSortHdr", ["Kısayol", "Mesaj", "Klasör"])
    for gr in Gruplar {
        n := 0, klasorSet := Map()
        for o in gr.ogeler
            if !o.sep {
                n += 1
                if (k := MesajKlasoru(o)) != ""
                    klasorSet[k] := 1
            }
        lv.Add("Check", gr.ad, n, klasorSet.Count)
    }
    lv.ModifyCol(1, 120), lv.ModifyCol(2, "90 Integer"), lv.ModifyCol(3, "90 Integer")
    og.Add("Text", "x20 y+12 w90", "Paket adı:")
    ad := og.Add("Edit", "x110 yp-3 w470 h26", "Mesajlar  " FormatTime(, "dd.MM.yyyy"))
    og.SetFont("s10 bold")
    bTamam := og.Add("Button", "x330 y+18 w140 h34 Default", "Kaydet...")
    og.SetFont("s10 norm")
    bIptal := og.Add("Button", "x+10 w110 h34", "Vazgeç")
    bTamam.OnEvent("Click", Tamam)
    bIptal.OnEvent("Click", (*) => og.Destroy())
    og.OnEvent("Close", (*) => og.Destroy())
    og.OnEvent("Escape", (*) => og.Destroy())
    TemaUygula(og)
    PencereSimgesi(og)
    baslik.SetFont("c" t.vurgu)
    secili := [], paketAdi := ""
    hwnd := og.Hwnd
    G.Opt("+Disabled")
    EkrandaGoster(og, "w600")
    WinWaitClose("ahk_id " hwnd)
    G.Opt("-Disabled")
    WinActivate("ahk_id " G.Hwnd)
    if !sonuc
        return
    if !secili.Length {
        Bildir("Kısayol seçilmedi", "Pakete en az bir kısayol seçmelisin.", "uyari", "Mesaj paketi")
        return
    }
    f := FileSelect("S16", A_Desktop "\mesaj_paketi_" FormatTime(, "yyyy-MM-dd") ".kpaket", "Paketi kaydet", "Mesaj paketi (*.kpaket)")
    if f = ""
        return
    if !RegExMatch(f, "i)\.kpaket$")
        f .= ".kpaket"
    n := 0
    for gr in secili
        for o in gr.ogeler
            n += !o.sep
    bas := "; KISAYOL-PAKET 1`n; ad: " paketAdi "`n; tarih: " FormatTime(, "dd.MM.yyyy HH:mm") "`n; mesaj: " n "`n`n"
    try {
        DosyaYaz(f, bas Serilestir(secili))
        Log("BILGI", "Mesaj paketi oluşturuldu: " f " (" n " mesaj)")
        Bildir("Paket hazır", secili.Length " kısayol, " n " mesaj kaydedildi:`n" f "`n`nBu dosyayı paylaşabilirsin.", "tamam", "Mesaj paketi")
    } catch as e
        Bildir("Kaydedilemedi", e.Message, "hata", "Mesaj paketi")
    return

    Tamam(*) {
        r := 0
        while r := lv.GetNext(r, "C")
            secili.Push(Gruplar[r])
        paketAdi := Trim(ad.Value)
        sonuc := true
        og.Destroy()
    }
}

; paketteki bir kısayolu kendi kısayolunla karşılaştırır
PaketKarsilastir(pg) {
    sonuc := {pg: pg, g: "", yeni: [], degisen: [], fazla: 0, ayni: 0}
    for g in Gruplar
        if g.hk = pg.hk
            sonuc.g := g
    if !IsObject(sonuc.g) {
        for o in pg.ogeler
            if !o.sep
                sonuc.yeni.Push(o)
        return sonuc
    }
    metinler := Map(), etiketler := Map()
    for o in sonuc.g.ogeler {
        if o.sep
            continue
        metinler[o.metin] := o
        if o.etiket != ""
            etiketler[o.etiket] := etiketler.Has(o.etiket) ? "" : o      ; aynı etiket iki kez -> eşleştirme yok
    }
    kullanilan := Map()
    for o in pg.ogeler {
        if o.sep
            continue
        if metinler.Has(o.metin) {
            sonuc.ayni += 1
            kullanilan[o.metin] := 1
        } else if o.etiket != "" && etiketler.Has(o.etiket) && IsObject(etiketler[o.etiket]) {
            sonuc.degisen.Push([etiketler[o.etiket], o])               ; aynı ad, metni değişmiş
            kullanilan[etiketler[o.etiket].metin] := 1
        } else
            sonuc.yeni.Push(o)
    }
    for metin in metinler
        if !kullanilan.Has(metin)
            sonuc.fazla += 1
    return sonuc
}

PaketYukle(*) {
    global Gruplar
    f := FileSelect(1, A_Desktop, "Mesaj paketini seç", "Mesaj paketi (*.kpaket; *.txt)")
    if f = ""
        return
    icerik := DosyaOku(f)
    paket := MetinCoz(icerik).gruplar
    if !paket.Length {
        Bildir("Paket okunamadı", "Bu dosyada mesaj bulunamadı:`n" f, "hata", "Mesaj paketi")
        return
    }
    paketAdi := RegExMatch(icerik, "m)^; ad: (.*)$", &m) ? Trim(m[1], " `t`r") : (SplitPath(f, , , , &adYok), adYok)
    tarih := RegExMatch(icerik, "m)^; tarih: (.*)$", &m) ? Trim(m[1], " `t`r") : ""
    karsi := []
    toplam := 0
    for pg in paket {
        karsi.Push(PaketKarsilastir(pg))
        for o in pg.ogeler
            toplam += !o.sep
    }

    ; ---- önizleme penceresi ----
    t := AktifTema()
    sonuc := false, secim := 1, secili := []
    og := Gui("+Owner" G.Hwnd " -MinimizeBox", "Mesaj paketi yükle")
    og.SetFont("s10", "Segoe UI")
    og.SetFont("s13 bold")
    baslik := og.Add("Text", "x20 y18 w620", "📦  " paketAdi)
    og.SetFont("s10 norm")
    TemaSoluk(og.Add("Text", "x20 y+4 w620 cGray", (tarih != "" ? tarih "  •  " : "") paket.Length " kısayol  •  " toplam " mesaj"))
    og.SetFont("s10 bold")
    og.Add("Text", "x20 y+14 w620", "Ne değişecek?")
    og.SetFont("s10 norm")
    lv := og.Add("ListView", "x20 y+6 w620 h210 Checked -Multi Grid NoSortHdr", ["Kısayol", "Durum", "Yeni", "Değişen", "Sende fazla"])
    for k in karsi {
        if !IsObject(k.g)
            durum := "Yeni kısayol"
        else if !k.yeni.Length && !k.degisen.Length
            durum := "Zaten güncel"
        else
            durum := "Güncellenecek"
        islem := !IsObject(k.g) || k.yeni.Length || k.degisen.Length
        lv.Add(islem ? "Check" : "", k.pg.ad, durum, k.yeni.Length, k.degisen.Length, k.fazla)
    }
    lv.ModifyCol(1, 110), lv.ModifyCol(2, 150), lv.ModifyCol(3, "80 Integer"), lv.ModifyCol(4, "90 Integer"), lv.ModifyCol(5, "100 Integer")
    og.SetFont("s10 bold")
    r1 := og.Add("Radio", "x20 y+14 w620 Checked", "Güncelle  (önerilen)")
    og.SetFont("s9 norm")
    TemaSoluk(og.Add("Text", "x38 y+2 w600 cGray", "Yeni mesajlar eklenir, adı aynı olup metni değişenler güncellenir. Senin eklediğin mesajlara dokunulmaz."))
    og.SetFont("s10 bold")
    r2 := og.Add("Radio", "x20 y+10 w620", "Birebir eşitle")
    og.SetFont("s9 norm")
    TemaSoluk(og.Add("Text", "x38 y+2 w600 cGray", "İşaretli kısayollar paketteki hâline getirilir. «Sende fazla» olan mesajlar silinir."))
    og.SetFont("s9 norm")
    TemaSoluk(og.Add("Text", "x20 y+14 w620 cGray", "Uygulamadan önce otomatik yedek alınır. Beğenmezsen Düzen › Geri al ile geri dönebilirsin."))
    og.SetFont("s10 bold")
    bTamam := og.Add("Button", "x390 y+16 w140 h34 Default", "Uygula")
    og.SetFont("s10 norm")
    bIptal := og.Add("Button", "x+10 w110 h34", "Vazgeç")
    bTamam.OnEvent("Click", Tamam)
    bIptal.OnEvent("Click", (*) => og.Destroy())
    og.OnEvent("Close", (*) => og.Destroy())
    og.OnEvent("Escape", (*) => og.Destroy())
    TemaUygula(og)
    PencereSimgesi(og)
    baslik.SetFont("c" t.vurgu)
    hwnd := og.Hwnd
    G.Opt("+Disabled")
    EkrandaGoster(og, "w660")
    WinWaitClose("ahk_id " hwnd)
    G.Opt("-Disabled")
    WinActivate("ahk_id " G.Hwnd)
    if !sonuc || !secili.Length
        return

    ; ---- uygula ----
    GeriAlKaydet()
    eklenen := 0, guncellenen := 0, silinen := 0, yeniKisayol := 0
    for k in secili {
        if !IsObject(k.g) {
            Gruplar.Push(k.pg)
            yeniKisayol += 1
            eklenen += k.yeni.Length
        } else if secim = 2 {
            silinen += k.fazla
            eklenen += k.yeni.Length, guncellenen += k.degisen.Length
            k.g.ogeler := k.pg.ogeler
        } else {
            for cift in k.degisen {
                cift[1].metin := cift[2].metin
                cift[1].renk := Renk(cift[2])
                guncellenen += 1
            }
            for o in k.yeni {
                PaketMesajEkle(k.g, o)
                eklenen += 1
            }
        }
    }
    KisayollariKaydet()
    DosyaKaydet()
    try GrupListesiDoldur(1)
    Log("BILGI", "Mesaj paketi yüklendi: " paketAdi " (+" eklenen " yeni, " guncellenen " güncellenen, " silinen " silinen)")
    Bildir("Paket yüklendi"
        , eklenen " yeni mesaj eklendi`n" guncellenen " mesaj güncellendi"
        . (yeniKisayol ? "`n" yeniKisayol " yeni kısayol eklendi" : "")
        . (silinen ? "`n" silinen " mesaj silindi" : ""), "tamam", "Mesaj paketi")
    return

    Tamam(*) {
        r := 0
        while r := lv.GetNext(r, "C")
            secili.Push(karsi[r])
        secim := r2.Value ? 2 : 1
        sonuc := true
        og.Destroy()
    }
}

; yeni mesajı kendi klasöründeki son mesajın arkasına koyar (klasör yoksa sona)
PaketMesajEkle(g, o) {
    klasor := MesajKlasoru(o), yer := 0
    for i, x in g.ogeler
        if !x.sep && MesajKlasoru(x) = klasor
            yer := i
    yeni := {sep: false, etiket: o.etiket, metin: o.metin, renk: Renk(o)}
    if yer
        g.ogeler.InsertAt(yer + 1, yeni)
    else
        g.ogeler.Push(yeni)
}
