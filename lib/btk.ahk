; ============================================================
;  btk.ahk  -  Admin › Erişim engeli sorgusu (tib.zone)
;  https://tib.zone  üzerinden sorgular (güvenlik kodu yok):
;    POST https://tib.zone/api.php   {"domain":"www.site.com"}  ->  {"domain":..,"blocked":true/false}
;  - Tek sorgu : alan adını sorgular, sonucu tib.zone görünümünde resim olarak gösterir
;  - Toplu     : www.holiganbet7751.com  ->  7751, 7752 ... (+10) hepsini sırayla sorgular, liste resmi
;  Resim «📋 Görüntüyü kopyala» ile panoya alınır (Ctrl+V ile yapıştırılır).
;  (Eski internet.btk.gov.tr + güvenlik kodu yöntemi kaldırıldı.)
; ============================================================

TIB_ADRES() => "https://tib.zone/"

; güncel adresten alan adı:  https://www.holiganbet7719.com/  ->  www.holiganbet7719.com
BtkAlanAdi(adres) {
    adres := Trim(adres)
    adres := RegExReplace(adres, "i)^[a-z]+://", "")
    adres := RegExReplace(adres, "[/?#].*$", "")
    adres := RegExReplace(adres, ":\d+$", "")          ; varsa port (:443)
    return StrLower(adres)
}

; ---------- Admin sekmesinin sağ tarafına bölüm ----------
BtkBolumOlustur(y0) {
    global BtkK := Map()
    K := BtkK
    x := 556, w := 580, LX := 572
    G.SetFont("s10 bold")
    K["kutu"] := G.Add("GroupBox", "x" x " y" y0 " w" w " h560", "Erişim engeli sorgusu  (tib.zone)")
    G.SetFont("s9 norm")
    TemaSoluk(G.Add("Text", "x" LX " y" y0 + 24 " w548 cGray", "tib.zone  •  Türk ISP'leri üzerinden anlık kontrol  •  güvenlik kodu gerekmez"))
    G.SetFont("s10 norm")
    y := y0 + 52

    ; alan adı (Enter = sorgula)
    G.Add("Text", "x" LX " y" y + 4 " w90", "Alan adı:")
    K["alan"] := G.Add("Edit", "x" LX + 92 " y" y " w300 h26")
    b := G.Add("Button", "x" LX + 400 " y" y - 1 " w148 h28", "Güncel adresi al")
    b.OnEvent("Click", (*) => (K["alan"].Value := BtkAlanAdi(edAdres.Value != "" ? edAdres.Value : KayitliAdres())))
    y += 40

    ; tek sorgu | toplu sorgu
    G.SetFont("s10 bold")
    b := G.Add("Button", "x" LX + 92 " y" y " w170 h32", "🔎  Sorgula  (Enter)")
    b.OnEvent("Click", (*) => TibTekSorgu())
    G.SetFont("s10 norm")
    G.Add("Text", "x" LX + 282 " y" y + 7 " w68 Right", "Sonraki")
    K["adet"] := G.Add("Edit", "x" LX + 354 " y" y + 3 " w36 h26 Number Center Limit2", "10")
    G.SetFont("s10 bold")
    b := G.Add("Button", "x" LX + 398 " y" y " w150 h32", "📋  Toplu sorgula")
    G.SetFont("s10 norm")
    b.OnEvent("Click", (*) => TibTopluSorgu())
    y += 40
    G.SetFont("s9 norm")
    K["durum"] := TemaSoluk(G.Add("Text", "x" LX " y" y " w548 cGray", "Toplu sorgu: alan adındaki numaradan başlayıp sonraki adresleri de sorgular (ör. 7751 → 7761)."))
    G.SetFont("s10 norm")
    y += 24

    ; ---- sonuç: büyük durum satırı ----
    G.SetFont("s12 bold")
    K["sonuc"] := G.Add("Text", "x" LX " y" y " w548 h30 0x200", "")
    G.SetFont("s10 norm")
    y += 36

    ; sonuç görüntüsü (tib.zone görünümünde)
    K["bos"] := G.Add("Text", "x" LX " y" y " w548 h170 Border Center 0x200 BackgroundFFFFFF c999999", "Sorgu sonucu burada görünecek")
    K["resim2"] := G.Add("Picture", "x" LX " y" y " w548 h170 Hidden")
    K["resimY"] := y
    TemaAtla[K["bos"].Hwnd] := true
    y += 400
    G.SetFont("s10 bold")
    b := G.Add("Button", "x" LX " y" y " w220 h30", "📋  Görüntüyü kopyala")
    G.SetFont("s10 norm")
    b.OnEvent("Click", (*) => BtkResimKopyala())
    b := G.Add("Button", "x" LX + 228 " y" y " w180 h30", "tib.zone'u tarayıcıda aç")
    b.OnEvent("Click", (*) => Run(TIB_ADRES()))
    K["kutu"].Move(, , , y + 40 - y0)
    TemaAtla[K["sonuc"].Hwnd] := true
}

; Admin sekmesi açılınca: alan adını doldur
BtkHazirla() {
    if !IsSet(BtkK) || !IsObject(BtkK)
        return
    if BtkK["alan"].Value = ""
        BtkK["alan"].Value := BtkAlanAdi(edAdres.Value != "" ? edAdres.Value : KayitliAdres())
    if AdminSorgu = 1
        try BtkK["alan"].Focus()
}

; tib.zone'a tek alan adı sorar -> true (engelli) / false (temiz) / "" (cevap alınamadı, hata: açıklama)
TibSor(alan, &hata := "") {
    hata := ""
    try {
        http := ComObject("WinHttp.WinHttpRequest.5.1")
        http.SetTimeouts(8000, 8000, 20000, 25000)
        http.Open("POST", TIB_ADRES() "api.php", true)
        http.SetRequestHeader("Content-Type", "application/json")
        http.SetRequestHeader("User-Agent", TarayiciKimligi())
        http.SetRequestHeader("Origin", "https://tib.zone")
        http.SetRequestHeader("Referer", TIB_ADRES())
        HttpGonder(http, '{"domain":"' alan '"}', 25000)
        if http.Status != 200
            throw Error("HTTP " http.Status)
        cevap := http.ResponseText
    } catch as e {
        hata := BtkHataYazi(e.Message)
        return ""
    }
    if RegExMatch(cevap, '"blocked"\s*:\s*(true|false)', &m)
        return m[1] = "true"
    hata := "beklenmeyen cevap: " SubStr(RegExReplace(cevap, "\s+", " "), 1, 80)
    return ""
}

; ---------- tek sorgu ----------
TibTekSorgu() {
    global BtkMesgul
    K := BtkK
    alan := BtkAlanAdi(K["alan"].Value)
    if !RegExMatch(alan, "^[a-z0-9.-]+\.[a-z]{2,}$") {
        Bildir("Alan adı eksik", "Sorgulanacak alan adını yaz ya da «Güncel adresi al»a bas.", "uyari", "Erişim engeli")
        return
    }
    if IsSet(BtkMesgul) && BtkMesgul
        return
    BtkMesgul := true
    K["alan"].Value := alan
    K["durum"].Value := "Sorgulanıyor…  " alan
    K["sonuc"].Opt("c1565C0"), K["sonuc"].Value := "⏳  " alan "  —  sorgulanıyor…"
    try {
        sonuc := TibSor(alan, &hata)
        TibSonucYaz(alan, sonuc, hata)
        TibResimGuncelle(() => TibKartCiz(alan, sonuc))
        K["durum"].Value := "Son sorgu: " FormatTime(, "dd.MM.yyyy HH:mm:ss") "   •   «Görüntüyü kopyala» ile yetkiliye gönderebilirsin"
    } finally
        BtkMesgul := false
}

TibSonucYaz(alan, sonuc, hata) {
    K := BtkK
    if sonuc == "" {
        K["sonuc"].Opt("cE65100"), K["sonuc"].Value := "⚠  " alan "  —  sorgulanamadı (" hata ")"
        Log("UYARI", "Erişim engeli sorgusu (tib.zone): " alan " -> sorgulanamadı (" hata ")")
    } else if sonuc {
        K["sonuc"].Opt("cC62828"), K["sonuc"].Value := "⛔  " alan "  —  ERİŞİM ENGELLİ"
        Log("UYARI", "Erişim engeli sorgusu (tib.zone): " alan " -> ENGELLİ")
    } else {
        K["sonuc"].Opt("c2E7D32"), K["sonuc"].Value := "✔  " alan "  —  erişim temiz"
        Log("BILGI", "Erişim engeli sorgusu (tib.zone): " alan " -> temiz")
    }
}

; ---------- toplu sorgu: www.holiganbet7751.com -> 7751 ... 7761 ----------
TibAdresler(alan, adet) {
    if !RegExMatch(alan, "^(.*?)(\d+)(\.[a-z0-9.-]+)$", &m)       ; son numara: holiganbet[7751].com
        return [alan]
    n := Integer(m[2]), hane := StrLen(m[2]), liste := []
    loop adet + 1
        liste.Push(m[1] Format("{:0" hane "}", n + A_Index - 1) m[3])
    return liste
}

TibTopluSorgu() {
    global BtkMesgul
    K := BtkK
    alan := BtkAlanAdi(K["alan"].Value)
    if !RegExMatch(alan, "\d+\.[a-z0-9.-]+$") {
        Bildir("Numara bulunamadı", "Toplu sorgu için alan adında numara olmalı (ör. www.holiganbet7751.com).", "uyari", "Erişim engeli")
        return
    }
    adet := IsNumber(K["adet"].Value) ? Integer(K["adet"].Value) : 10
    adet := Min(Max(adet, 1), 15)
    K["adet"].Value := adet
    if IsSet(BtkMesgul) && BtkMesgul
        return
    BtkMesgul := true
    try {
        liste := []
        for a in TibAdresler(alan, adet)
            liste.Push({alan: a, durum: "bekliyor"})
        K["sonuc"].Opt("c1565C0"), K["sonuc"].Value := "⏳  Toplu sorgu: " liste.Length " adres"
        TibResimGuncelle(() => TibListeCiz(liste))
        temiz := 0, engelli := 0, hatali := 0
        for i, o in liste {
            K["durum"].Value := "Sorgulanıyor… " i " / " liste.Length "   " o.alan
            s := TibSor(o.alan, &hata)
            o.durum := s == "" ? "hata" : s ? "engelli" : "temiz"
            temiz += o.durum = "temiz", engelli += o.durum = "engelli", hatali += o.durum = "hata"
            TibResimGuncelle(() => TibListeCiz(liste))
        }
        if engelli {
            K["sonuc"].Opt("cC62828"), K["sonuc"].Value := "⛔  " engelli " adres ENGELLİ  •  " temiz " temiz" (hatali ? "  •  " hatali " sorgulanamadı" : "")
            SoundBeep(880, 120), SoundBeep(660, 160)
        } else
            K["sonuc"].Opt(hatali ? "cE65100" : "c2E7D32"), K["sonuc"].Value := (hatali ? "⚠  " : "✔  ") temiz " adres temiz" (hatali ? "  •  " hatali " sorgulanamadı" : "")
        engelliler := ""
        for o in liste
            if o.durum = "engelli"
                engelliler .= " " o.alan
        Log(engelli ? "UYARI" : "BILGI", "Toplu erişim sorgusu (tib.zone): " liste[1].alan " +" adet " -> " temiz " temiz, " engelli " engelli" (engelliler != "" ? " (" Trim(engelliler) ")" : "") ", " hatali " hata")
        K["durum"].Value := "Son toplu sorgu: " FormatTime(, "dd.MM.yyyy HH:mm:ss") "   •   «Görüntüyü kopyala» ile listeyi gönderebilirsin"
    } finally
        BtkMesgul := false
}

; resmi çizip gösterir; hata olursa sessizce geçmez, panele ve hata kaydına yazar
TibResimGuncelle(cizici) {
    try
        TibGoster(cizici())
    catch as e {
        Log("HATA", "Erişim sonucu resmi çizilemedi: " e.Message " (" e.What ", satır " e.Line ")")
        BtkK["bos"].Value := "Sonuç resmi çizilemedi: " e.Message
    }
}

; çizilen resmi panelde gösterir (genişlik 548, yükseklik orantılı, en çok 392)
TibGoster(dosya) {
    global BtkResimDosya := dosya
    K := BtkK
    DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", dosya, "Ptr*", &bmp := 0)
    DllCall("gdiplus\GdipGetImageWidth", "Ptr", bmp, "UInt*", &w := 0)
    DllCall("gdiplus\GdipGetImageHeight", "Ptr", bmp, "UInt*", &h := 0)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bmp)
    gw := 548, gh := w ? Round(h * gw / w) : 170
    if gh > 396
        gw := Round(gw * 396 / gh), gh := 396
    K["bos"].Visible := false
    K["resim2"].Move(, , gw, gh)
    K["resim2"].Value := "*w" gw " *h" gh " " dosya
    K["resim2"].Visible := (AktifSekme = 3 && AdminSorgu = 1)
}

; ---------- tib.zone görünümünde resim çizimi (GDI+) ----------
TibRenk() {
    static r := {zemin: 0x0B1120, kart: 0x0F172A, cizgi: 0x1E293B, yazi: 0xE2E8F0, soluk: 0x64748B
               , yesil: 0x22C55E, yesilZ: 0x0F2A2A, yesilC: 0x1E4D40, kirmizi: 0xEF4444, kirmiziZ: 0x2A1418, kirmiziC: 0x5B1F24
               , turuncu: 0xF59E0B, turuncuZ: 0x2A2112, turuncuC: 0x5B4520, mavi: 0x2563EB, giris: 0x080D1A}
    return r
}

TibCizim(W, H, ciz, dosya, zemin := "") {
    static tok := 0
    if !tok {
        DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
        si := Buffer(24, 0), NumPut("UInt", 1, si)
        DllCall("gdiplus\GdiplusStartup", "UPtr*", &t := 0, "Ptr", si, "Ptr", 0)
        tok := t
    }
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", W, "Int", H, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &bmp := 0)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &g := 0)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", g, "Int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", g, "Int", 4)
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", g, "UInt", 0xFF000000 | (zemin != "" ? zemin : TibRenk().zemin))
    c := {g: g}
    c.Kutu := (s, x, y, w, h, r, dolgu, cizgi := "") => TibYuvarlak(g, x, y, w, h, r, dolgu, cizgi)
    c.Yazi := (s, metin, x, y, w, h, renk, boyut, kalin := false, tip := "Consolas", hiza := 0) => TibYazi(g, metin, x, y, w, h, renk, boyut, kalin, tip, hiza)
    c.Daire := (s, x, y, r, renk) => TibDaire(g, x, y, r, renk)
    ciz(c)
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "Ptr", clsid)
    try FileDelete(dosya)
    DllCall("gdiplus\GdipSaveImageToFile", "Ptr", bmp, "WStr", dosya, "Ptr", clsid, "Ptr", 0)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", g)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bmp)
    if !FileExist(dosya)
        throw Error("PNG kaydedilemedi")
    return dosya
}

TibYuvarlak(g, x, y, w, h, r, dolgu, cizgi := "") {
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &p := 0)
    d := r * 2
    DllCall("gdiplus\GdipAddPathArc", "Ptr", p, "Float", x, "Float", y, "Float", d, "Float", d, "Float", 180, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", p, "Float", x + w - d, "Float", y, "Float", d, "Float", d, "Float", 270, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", p, "Float", x + w - d, "Float", y + h - d, "Float", d, "Float", d, "Float", 0, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", p, "Float", x, "Float", y + h - d, "Float", d, "Float", d, "Float", 90, "Float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "Ptr", p)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF000000 | dolgu, "Ptr*", &br := 0)
    DllCall("gdiplus\GdipFillPath", "Ptr", g, "Ptr", br, "Ptr", p)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    if cizgi != "" {
        DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000 | cizgi, "Float", 1, "Int", 2, "Ptr*", &pen := 0)
        DllCall("gdiplus\GdipDrawPath", "Ptr", g, "Ptr", pen, "Ptr", p)
        DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    }
    DllCall("gdiplus\GdipDeletePath", "Ptr", p)
}

TibDaire(g, x, y, r, renk) {
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF000000 | renk, "Ptr*", &br := 0)
    DllCall("gdiplus\GdipFillEllipse", "Ptr", g, "Ptr", br, "Float", x - r, "Float", y - r, "Float", r * 2, "Float", r * 2)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

TibYazi(g, metin, x, y, w, h, renk, boyut, kalin := false, tip := "Consolas", hiza := 0) {
    if DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", tip, "Ptr", 0, "Ptr*", &fam := 0)
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI", "Ptr", 0, "Ptr*", &fam := 0)
    DllCall("gdiplus\GdipCreateFont", "Ptr", fam, "Float", boyut, "Int", kalin ? 1 : 0, "Int", 2, "Ptr*", &font := 0)
    DllCall("gdiplus\GdipCreateStringFormat", "Int", 0x1000, "Int", 0, "Ptr*", &fmt := 0)   ; tek satır
    DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", fmt, "Int", hiza)
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "Ptr", fmt, "Int", 1)                  ; dikey ortala
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF000000 | renk, "Ptr*", &br := 0)
    rc := Buffer(16), NumPut("Float", x, "Float", y, "Float", w, "Float", h, rc)
    DllCall("gdiplus\GdipDrawString", "Ptr", g, "WStr", metin, "Int", -1, "Ptr", font, "Ptr", rc, "Ptr", fmt, "Ptr", br)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    DllCall("gdiplus\GdipDeleteStringFormat", "Ptr", fmt)
    DllCall("gdiplus\GdipDeleteFont", "Ptr", font)
    DllCall("gdiplus\GdipDeleteFontFamily", "Ptr", fam)
}

; durum simgesi: yeşil ✓ / kırmızı ⊘ / turuncu ! / gri …
TibSimge(c, cx, cy, yc, durum) {          ; (AHK'de r ile R aynı değişken: yarıçap "yc")
    Rk := TibRenk()
    renk := durum = "temiz" ? Rk.yesil : durum = "engelli" ? Rk.kirmizi : durum = "hata" ? Rk.turuncu : Rk.soluk
    c.Daire(cx, cy, yc, renk)
    isaret := durum = "temiz" ? "✓" : durum = "engelli" ? "✕" : durum = "hata" ? "!" : "…"
    c.Yazi(isaret, cx - yc, cy - yc, yc * 2, yc * 2, Rk.zemin, yc * 1.15, true, "Segoe UI Symbol", 1)
}

; tek sorgu kartı (tib.zone'daki gibi: adres kutusu + SORGULA + sonuç kartı)
TibKartCiz(alan, sonuc) {
    durum := sonuc == "" ? "hata" : sonuc ? "engelli" : "temiz"
    Ciz(c) {
        R := TibRenk()
        c.Kutu(20, 20, 412, 44, 10, R.giris, R.cizgi)
        c.Yazi("🔗", 30, 20, 26, 44, R.soluk, 12, false, "Segoe UI Emoji")
        c.Yazi(alan, 62, 20, 364, 44, R.yazi, 12.5)
        c.Kutu(446, 20, 126, 44, 10, R.mavi)
        c.Yazi("SORGULA", 446, 20, 126, 44, 0xFFFFFF, 11, true, "Consolas", 1)
        z := durum = "temiz" ? R.yesilZ : durum = "engelli" ? R.kirmiziZ : R.turuncuZ
        k := durum = "temiz" ? R.yesilC : durum = "engelli" ? R.kirmiziC : R.turuncuC
        yr := durum = "temiz" ? R.yesil : durum = "engelli" ? R.kirmizi : R.turuncu
        c.Kutu(20, 84, 552, 76, 10, z, k)
        TibSimge(c, 57, 122, 12, durum)
        c.Yazi(durum = "temiz" ? "ERİŞİM TEMİZ" : durum = "engelli" ? "ERİŞİM ENGELLİ" : "SORGULANAMADI", 86, 94, 470, 30, yr, 13.5, true)
        c.Yazi(alan, 86, 122, 470, 24, R.soluk, 10)
    }
    return TibCizim(592, 180, Ciz, A_Temp "\tib_sonuc.png")
}

; toplu sorgu listesi (tib.zone'daki SONUÇLAR paneli gibi)
TibListeCiz(liste) {
    temiz := 0, engelli := 0, bekleyen := 0
    for o in liste
        temiz += o.durum = "temiz", engelli += o.durum = "engelli", bekleyen += (o.durum = "bekliyor" || o.durum = "hata")
    satirH := 38, ust := 108
    H := ust + liste.Length * satirH + 14
    Ciz(c) {
        R := TibRenk()
        c.Kutu(8, 8, 606, H - 16, 12, R.kart, R.cizgi)
        c.Yazi("▤  SONUÇLAR", 28, 18, 300, 34, 0x60A5FA, 11, true)
        ; sağ üst sayaçlar: ● temiz  ● engelli  ● bekleyen
        x := 500
        for s in [[R.yesil, temiz], [R.kirmizi, engelli], [R.soluk, bekleyen]] {
            c.Daire(x, 35, 4, s[1])
            c.Yazi(String(s[2]), x + 8, 22, 26, 26, R.yazi, 10, true)
            x += 36
        }
        ; filtre etiketleri (sayılarla)
        x := 26
        for f in [["TÜMÜ", liste.Length, R.mavi], ["TEMİZ", temiz, R.cizgi], ["ENGELLİ", engelli, R.cizgi]] {
            gen := StrLen(f[1]) * 9 + 64
            c.Kutu(x, 62, gen, 30, 15, f[3] = R.mavi ? 0x172554 : R.kart, f[3] = R.mavi ? 0x3B82F6 : R.cizgi)
            c.Yazi(f[1], x + 14, 62, gen - 44, 30, f[3] = R.mavi ? 0x93C5FD : R.soluk, 9.5, true)
            c.Kutu(x + gen - 32, 69, 22, 16, 8, R.cizgi)
            c.Yazi(String(f[2]), x + gen - 32, 69, 22, 16, R.soluk, 8.5, false, "Consolas", 1)
            x += gen + 8
        }
        c.Kutu(8, ust - 4, 606, 2, 1, 0x3B82F6)
        y := ust
        for o in liste {
            if A_Index > 1
                c.Kutu(8, y, 606, 1, 0, R.cizgi)
            TibSimge(c, 40, y + satirH / 2, 10, o.durum)
            c.Yazi(o.alan, 64, y, 380, satirH, R.yazi, 11.5, true)
            et := o.durum = "temiz" ? "TEMİZ" : o.durum = "engelli" ? "ENGELLİ" : o.durum = "hata" ? "HATA" : "…"
            ey := o.durum = "temiz" ? R.yesil : o.durum = "engelli" ? R.kirmizi : o.durum = "hata" ? R.turuncu : R.soluk
            ez := o.durum = "temiz" ? R.yesilZ : o.durum = "engelli" ? R.kirmiziZ : o.durum = "hata" ? R.turuncuZ : R.cizgi
            gen := StrLen(et) * 9 + 22
            c.Kutu(588 - gen, y + 8, gen, 22, 8, ez)
            c.Yazi(et, 588 - gen, y + 8, gen, 22, ey, 9, true, "Consolas", 1)
            y += satirH
        }
    }
    return TibCizim(622, H, Ciz, A_Temp "\tib_toplu.png")
}

; sonuç resmini panoya kopyalar (Ctrl+V ile WhatsApp / Telegram / e-postaya yapıştırılır)
BtkResimKopyala() {
    K := BtkK
    if !IsSet(BtkResimDosya) || BtkResimDosya = "" || !FileExist(BtkResimDosya) {
        K["durum"].Value := "Önce bir sorgu yap, sonra kopyala."
        return
    }
    K["durum"].Value := PanoyaResim(BtkResimDosya)
}

; ---- ortak yardımcılar (Güvenli İnternet de kullanır) ----
; uzun Windows hata metnini kısaltır
BtkHataYazi(hata) {
    if InStr(hata, "0x80072EFE") || InStr(hata, "0x80072EFF")
        return "site bağlantıyı kesti"
    if InStr(hata, "0x80072EE2") || InStr(hata, "cevap vermedi")
        return "site cevap vermedi"
    if InStr(hata, "0x80072EE7")
        return "site bulunamadı / internet yok"
    return SubStr(RegExReplace(hata, "\s+", " "), 1, 90)
}

; WinHttp'ye güncel TLS sürümlerini aç (TLS 1.2 + 1.3; 1.3 desteklenmiyorsa sadece 1.2)
TlsAyarla(http) {
    try http.Option[9] := 0x2A80                ; TLS1.0|1.1|1.2|1.3
    catch
        try http.Option[9] := 0xA80             ; TLS1.0|1.1|1.2
}

; Windows 10/11'deki curl.exe ile istek (çerezler dosyada tutulur). Program donmaz.
CurlIste(adres, cikti, cerez, veri := "", referer := "") {
    exe := A_WinDir "\System32\curl.exe"
    if !FileExist(exe)
        throw Error("curl.exe bulunamadı")
    hataDosya := A_Temp "\ks_curl_hata.txt"
    try FileDelete(hataDosya)
    arg := '-s -S -L --ssl-no-revoke --max-time 15 -A "' TarayiciKimligi() '" -H "Accept-Language: tr-TR,tr;q=0.9"'
        . ' -c "' cerez '" -b "' cerez '" -o "' cikti '" --stderr "' hataDosya '"'
    if referer != ""
        arg .= ' -e "' referer '"'
    if veri != ""
        arg .= ' --data-raw "' veri '"'
    kod := RunWait('"' exe '" ' arg ' "' adres '"', A_Temp, "Hide")
    if kod != 0 {
        msj := ""
        try msj := Trim(FileRead(hataDosya))
        throw Error("curl hata " kod (msj != "" ? ": " msj : ""))
    }
}

; ---- ortak yardımcılar (BTK ve Güvenli İnternet) ----
; İsteği gönderir ama programı DONDURMAZ: cevap beklenirken pencereler çalışmaya devam eder.
; (Önceden istek bitene kadar her şey kilitleniyordu; site yavaşsa admin paneli 30-60 sn donuyordu.)
HttpGonder(http, veri := "", enFazlaMs := 15000) {
    if veri = ""
        http.Send()
    else
        http.Send(veri)
    bitis := A_TickCount + enFazlaMs
    while !http.WaitForResponse(0) {
        if A_TickCount > bitis {
            try http.Abort()
            throw Error("site " enFazlaMs // 1000 " sn içinde cevap vermedi")
        }
        Sleep(25)                                               ; bu arada pencereler / kısayollar çalışır
    }
}
TarayiciKimligi() => "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36"

; göreli adresi tam adrese çevirir:  "secureimage/x.php" + "https://site/a/"  ->  "https://site/a/secureimage/x.php"
TamAdres(adres, taban) {
    if RegExMatch(adres, "i)^https?://")
        return adres
    RegExMatch(taban, "i)^(https?://[^/]+)", &kok)
    if SubStr(adres, 1, 2) = "//"
        return "https:" adres
    if SubStr(adres, 1, 1) = "/"
        return kok[1] adres
    return RegExReplace(taban, "[^/]*$") adres
}

; resmi indirip dosyaya yazar; resim gelmezse anlaşılır bir hata verir
HttpResimKaydet(http, adres, referer, dosya) {
    http.Open("GET", adres, true)
    http.SetRequestHeader("User-Agent", TarayiciKimligi())
    http.SetRequestHeader("Referer", referer)
    http.SetRequestHeader("Accept", "image/avif,image/webp,image/png,image/*,*/*;q=0.8")
    HttpGonder(http)
    if http.Status != 200
        throw Error("güvenlik kodu resmi gelmedi (HTTP " http.Status ")")
    tur := ""
    try tur := http.GetResponseHeader("Content-Type")
    govde := http.ResponseBody
    boyut := 0
    try boyut := govde.MaxIndex() + 1                          ; bayt dizisinin uzunluğu
    if boyut < 50
        throw Error("güvenlik kodu resmi boş geldi" (tur != "" ? " (" tur ")" : ""))
    if tur != "" && !InStr(tur, "image")
        throw Error("resim yerine başka bir şey geldi (" tur ")")
    st := ComObject("ADODB.Stream")
    st.Type := 1, st.Open(), st.Write(govde), st.SaveToFile(dosya, 2), st.Close()
}

; PNG dosyasını panoya resim olarak koyar: CF_DIB (her program) + "PNG" (Telegram, tarayıcılar…)
; Dönen değer: durum çubuğu yazısı
PanoyaResim(dosya) {
    ; 1) PNG -> GDI bitmap (GDI+ ile, beyaz zemin)
    DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
    si := Buffer(24, 0), NumPut("UInt", 1, si)
    DllCall("gdiplus\GdiplusStartup", "UPtr*", &tok := 0, "Ptr", si, "Ptr", 0)
    DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", dosya, "Ptr*", &gb := 0)
    if !gb
        return "Resim okunamadı, tekrar sorgula."
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", gb, "Ptr*", &hbm := 0, "UInt", 0xFFFFFFFF)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", gb)
    if !hbm
        return "Resim hazırlanamadı."
    bm := Buffer(32, 0)
    DllCall("GetObject", "Ptr", hbm, "Int", bm.Size, "Ptr", bm)
    w := NumGet(bm, 4, "Int"), h := NumGet(bm, 8, "Int")
    satir := ((w * 24 + 31) // 32) * 4, bayt := satir * h

    ; 2) CF_DIB bloğu: BITMAPINFOHEADER + 24 bit pikseller
    hDib := DllCall("GlobalAlloc", "UInt", 0x42, "UPtr", 40 + bayt, "Ptr")
    p := DllCall("GlobalLock", "Ptr", hDib, "Ptr")
    NumPut("UInt", 40, "Int", w, "Int", h, "UShort", 1, "UShort", 24, "UInt", 0, "UInt", bayt, p)
    hdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    DllCall("GetDIBits", "Ptr", hdc, "Ptr", hbm, "UInt", 0, "UInt", h, "Ptr", p + 40, "Ptr", p, "UInt", 0)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdc)
    DllCall("GlobalUnlock", "Ptr", hDib)
    DllCall("DeleteObject", "Ptr", hbm)

    ; 3) "PNG" biçimi: dosyanın kendisi
    f := FileOpen(dosya, "r"), n := f.Length
    hPng := DllCall("GlobalAlloc", "UInt", 0x42, "UPtr", n, "Ptr")
    pp := DllCall("GlobalLock", "Ptr", hPng, "Ptr")
    f.RawRead(pp, n), f.Close()
    DllCall("GlobalUnlock", "Ptr", hPng)
    pngBicim := DllCall("RegisterClipboardFormat", "Str", "PNG", "UInt")

    ; 4) panoya yaz (pano meşgulse birkaç kez dene)
    loop 10 {
        if DllCall("OpenClipboard", "Ptr", A_ScriptHwnd) {
            DllCall("EmptyClipboard")
            DllCall("SetClipboardData", "UInt", 8, "Ptr", hDib)      ; CF_DIB
            DllCall("SetClipboardData", "UInt", pngBicim, "Ptr", hPng)
            DllCall("CloseClipboard")
            Log("BILGI", "Sonuç görüntüsü panoya kopyalandı (" w "x" h ")")
            return "✔ Görüntü panoya kopyalandı — yapıştırmak için Ctrl+V"
        }
        Sleep(60)
    }
    DllCall("GlobalFree", "Ptr", hDib), DllCall("GlobalFree", "Ptr", hPng)
    return "Pano başka bir program tarafından kullanılıyor, tekrar dene."
}

; HTML -> düz metin (etiketleri ve &..; kodlarını temizler, satırları korur)
; html'de pos'taki <div ...> etiketinin içeriği (iç içe div'ler sayılarak, kapanan </div>'e kadar)
DivIcerik(html, pos) {
    bas := InStr(html, ">", , pos) + 1
    derinlik := 1, i := bas
    while derinlik > 0 && (j := RegExMatch(html, "i)<(/?)div\b", &m, i)) {
        derinlik += m[1] = "/" ? -1 : 1
        if derinlik = 0
            return SubStr(html, bas, j - bas)
        i := j + m.Len
    }
    return SubStr(html, bas, 8000)
}

BtkDuzMetin(h) {
    h := RegExReplace(h, "i)<br\s*/?>|</(div|p|tr|li|table)>", "`n")
    h := RegExReplace(h, "s)<[^>]*>", "")
    for k, v in Map("&nbsp;", " ", "&amp;", "&", "&quot;", '"', "&#39;", "'", "&lt;", "<", "&gt;", ">", "&#x3D;", "=")
        h := StrReplace(h, k, v)
    h := RegExReplace(h, "[ \t\r]+", " ")
    h := RegExReplace(h, " ?\n ?", "`n")
    h := RegExReplace(h, "\n{2,}", "`n")
    return Trim(h, " `t`n")
}

; adres çubuğu / form verisi için kodlama (UTF-8 %XX)
UriKodla(s) {
    buf := Buffer(StrPut(s, "UTF-8")), StrPut(s, buf, "UTF-8")
    sonuc := ""
    loop buf.Size - 1 {
        c := NumGet(buf, A_Index - 1, "UChar")
        if (c >= 0x30 && c <= 0x39) || (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A) || c = 0x2D || c = 0x2E || c = 0x5F
            sonuc .= Chr(c)
        else
            sonuc .= Format("%{:02X}", c)
    }
    return sonuc
}

; ---------- Enter = sorgula (Erişim engeli alan adı kutusu ve Güvenli İnternet kod kutusu) ----------
KodEnterKur() {
    HotIf((*) => WinActive("ahk_id " G.Hwnd) && KodKutusu() != "")
    Hotkey("Enter", (*) => KodEnter())
    Hotkey("NumpadEnter", (*) => KodEnter())
    HotIf()
}

; odaktaki kutu: "B" (erişim engeli alan adı), "G" (Güvenli İnternet kodu) ya da ""
KodKutusu() {
    try h := ControlGetFocus("ahk_id " G.Hwnd)
    catch
        return ""
    if IsObject(BtkK) && (BtkK["alan"].Hwnd = h || BtkK["adet"].Hwnd = h)
        return "B"
    if IsObject(GuvK) && GuvK["kod"].Hwnd = h
        return "G"
    return ""
}

KodEnter() {
    switch KodKutusu() {
        case "B": TibTekSorgu()
        case "G": GuvSorgula()
    }
}
