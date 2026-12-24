; ============================================================
;  guvenli.ahk  -  Admin › Güvenli İnternet sorgusu
;  guvenlinet.org.tr/sorgula  (Aile / Çocuk profili)  — 2026-11 yeni sayfa yapısı:
;    1) GET /sorgula  -> csrf_token + güvenlik kodu resmi (/captcha/captcha.php), aynı oturum çerezi
;    2) kodu KULLANICI yazar  ->  POST /sorgula  (csrf_token, domain_name, security_code)
;    3) sonuç tablosu (Sorgulanan Alan Adı | Aile Profili | Çocuk Profili) sitedeki gibi
;       resim olarak çizilir, panoya kopyalanabilir
; ============================================================

GUV_ADRES() => "https://www.guvenlinet.org.tr/"

; www.holiganbet7719.com -> holiganbet7719.com
GuvAlanAdi(adres) => RegExReplace(BtkAlanAdi(adres), "i)^www\d*\.", "")

; ---------- Admin › sağ sütun: BTK sorgusunun yanında ikinci sekme ----------
GuvBolumOlustur(y0) {
    global GuvK := Map()
    K := GuvK
    x := 556, w := 580, LX := 572
    G.SetFont("s10 bold")
    K["kutu"] := G.Add("GroupBox", "x" x " y" y0 " w" w " h500", "Güvenli İnternet sorgusu  (Aile / Çocuk profili)")
    G.SetFont("s9 norm")
    TemaSoluk(G.Add("Text", "x" LX " y" y0 + 24 " w548 cGray", "guvenlinet.org.tr/sorgula  •  güvenlik kodunu sen yazarsın, sonuç burada görünür"))
    G.SetFont("s10 norm")
    y := y0 + 52

    G.Add("Text", "x" LX " y" y + 4 " w90", "Alan adı:")
    K["alan"] := G.Add("Edit", "x" LX + 92 " y" y " w300 h26")
    b := G.Add("Button", "x" LX + 400 " y" y - 1 " w148 h28", "Güncel adresi al")
    b.OnEvent("Click", (*) => (K["alan"].Value := GuvAlanAdi(edAdres.Value != "" ? edAdres.Value : KayitliAdres())))
    y += 40

    ; büyük kod resmi | ↻ | kod kutusu (Enter = sorgula) + Sorgula
    G.Add("Text", "x" LX " y" y + 26 " w90", "Güvenlik kodu:")
    K["resim"] := G.Add("Picture", "x" LX + 92 " y" y " w260 h72 Border")
    b := G.Add("Button", "x" LX + 358 " y" y + 21 " w34 h30", "↻")
    b.OnEvent("Click", (*) => GuvKodYenile(true))
    G.SetFont("s16 bold")
    K["kod"] := G.Add("Edit", "x" LX + 398 " y" y " w150 h36 Center Limit8")
    G.SetFont("s10 bold")
    b := G.Add("Button", "x" LX + 398 " y" y + 40 " w150 h32", "🔎  Sorgula  (Enter)")
    G.SetFont("s10 norm")
    b.OnEvent("Click", (*) => GuvSorgula())
    y += 82
    G.SetFont("s9 norm")
    K["durum"] := TemaSoluk(G.Add("Text", "x" LX " y" y " w548 cGray", ""))
    G.SetFont("s10 norm")
    y += 26
    G.SetFont("s12 bold")
    K["sonuc"] := G.Add("Text", "x" LX " y" y " w548 h30 0x200", "")
    G.SetFont("s10 norm")
    TemaAtla[K["sonuc"].Hwnd] := true
    y += 38

    K["bos"] := G.Add("Text", "x" LX " y" y " w548 h90 Border Center 0x200 BackgroundFFFFFF c999999", "Sorgu sonucu burada görünecek")
    K["resim2"] := G.Add("Picture", "x" LX " y" y " w548 h90 Hidden")
    TemaAtla[K["bos"].Hwnd] := true
    y += 110
    G.SetFont("s10 bold")
    b := G.Add("Button", "x" LX " y" y " w220 h30", "📋  Görüntüyü kopyala")
    G.SetFont("s10 norm")
    b.OnEvent("Click", (*) => GuvResimKopyala())
    b := G.Add("Button", "x" LX + 228 " y" y " w180 h30", "Sayfayı tarayıcıda aç")
    b.OnEvent("Click", (*) => Run(GUV_ADRES() "sorgula"))
    K["kutu"].Move(, , , y + 40 - y0)
}

GuvHazirla() {
    if !IsObject(GuvK)
        return
    if GuvK["alan"].Value = ""
        GuvK["alan"].Value := GuvAlanAdi(edAdres.Value != "" ? edAdres.Value : KayitliAdres())
    if !GuvHazir
        GuvKodYenile(true)
    else if AdminSorgu = 2
        try GuvK["kod"].Focus()
}

GuvKodYenile(mesaj := true) {
    global GuvMesgul
    if IsSet(GuvMesgul) && GuvMesgul                            ; zaten kod alınıyor
        return
    GuvMesgul := true
    try GuvKodYenile2(mesaj)
    finally
        GuvMesgul := false
}

GuvKodYenile2(mesaj) {
    global GuvHttp, GuvHazir, GuvCsrf
    GuvHazir := false
    K := GuvK
    if mesaj
        K["durum"].Value := "Güvenlik kodu alınıyor…"
    try {
        GuvHttp := ComObject("WinHttp.WinHttpRequest.5.1")
        GuvHttp.SetTimeouts(5000, 5000, 10000, 15000)
        GuvHttp.Open("GET", GUV_ADRES() "sorgula", true)
        GuvHttp.SetRequestHeader("User-Agent", TarayiciKimligi())
        HttpGonder(GuvHttp)
        if GuvHttp.Status != 200
            throw Error("sayfa yanıt vermedi (HTTP " GuvHttp.Status ")")
        sayfa := GuvHttp.ResponseText
        ; form güvenlik anahtarı (her oturumda değişir, sorguyla birlikte geri gönderilir)
        GuvCsrf := ""
        if RegExMatch(sayfa, "i)<input[^>]*name\s*=\s*[`"']csrf_token[`"'][^>]*>", &inp)
            && RegExMatch(inp[0], "i)value\s*=\s*[`"']([^`"']*)", &v)
            GuvCsrf := v[1]
        ; güvenlik kodu resmi: sayfadaki <img src=".../captcha...">  (yoksa bilinen adres)
        resimAdres := GUV_ADRES() "captcha/captcha.php"
        if RegExMatch(sayfa, "i)<img[^>]+src\s*=\s*[`"']([^`"']*captcha[^`"']*)[`"']", &m)
            resimAdres := TamAdres(StrReplace(m[1], "&amp;", "&"), GUV_ADRES() "sorgula")
        resimAdres .= (InStr(resimAdres, "?") ? "&" : "?") "t=" A_TickCount
        f := A_Temp "\guvenlinet_kod.png"
        HttpResimKaydet(GuvHttp, resimAdres, GUV_ADRES() "sorgula", f)
        K["resim"].Value := "*w260 *h72 " f
        K["kod"].Value := ""
        if mesaj
            K["durum"].Value := "Resimdeki kodu yazıp Sorgula'ya bas  (okunmuyorsa ↻ ile yenile)"
        GuvHazir := true
        if AdminSorgu = 2
            try K["kod"].Focus()
    } catch as e {
        K["durum"].Value := "guvenlinet.org.tr'ye ulaşılamadı: " e.Message
        Log("HATA", "Güvenli İnternet güvenlik kodu alınamadı: " e.Message)
    }
}

GuvSorgula() {
    global GuvHazir
    K := GuvK
    alan := GuvAlanAdi(K["alan"].Value), kod := Trim(K["kod"].Value)
    if alan = "" || !InStr(alan, ".") {
        Bildir("Alan adı eksik", "Sorgulanacak alan adını yaz ya da «Güncel adresi al»a bas.", "uyari", "Güvenli İnternet")
        return
    }
    if kod = "" {
        Bildir("Güvenlik kodu boş", "Resimdeki güvenlik kodunu yazmalısın.", "uyari", "Güvenli İnternet")
        return
    }
    if !IsObject(GuvHttp) {
        GuvKodYenile(true)
        return
    }
    if IsSet(GuvMesgul) && GuvMesgul
        return
    K["durum"].Value := "Sorgulanıyor…"
    try {
        GuvHttp.Open("POST", GUV_ADRES() "sorgula", true)
        GuvHttp.SetRequestHeader("User-Agent", TarayiciKimligi())
        GuvHttp.SetRequestHeader("Referer", GUV_ADRES() "sorgula")
        GuvHttp.SetRequestHeader("Origin", RTrim(GUV_ADRES(), "/"))
        GuvHttp.SetRequestHeader("Content-Type", "application/x-www-form-urlencoded")
        HttpGonder(GuvHttp, "csrf_token=" UriKodla(GuvCsrf) "&domain_name=" UriKodla(alan) "&security_code=" UriKodla(kod))
        st := ComObject("ADODB.Stream")
        st.Type := 1, st.Open(), st.Write(GuvHttp.ResponseBody), st.Position := 0
        st.Type := 2, st.Charset := "utf-8"
        html := st.ReadText(), st.Close()
    } catch as e {
        K["durum"].Value := "Sorgu gönderilemedi: " e.Message
        Log("HATA", "Güvenli İnternet sorgusu gönderilemedi: " e.Message)
        return
    }
    GuvSonucGoster(alan, html)
    GuvHazir := false
    GuvKodYenile(false)                      ; kod tek kullanımlık -> yenisini hazırla
}

GuvSonucGoster(alan, html) {
    global GuvResimDosya
    K := GuvK
    temiz := RegExReplace(html, "is)<script.*?</script>|<style.*?</style>|<!--.*?-->", "")
    ; sonuç tablosu: başlığında "Aile" ve "Çocuk" geçen tablo
    tablo := ""
    pos := 1
    while pos := RegExMatch(temiz, "is)<table\b.*?</table>", &t, pos) {
        pos += t.Len
        if InStr(t[0], "Aile") && (InStr(t[0], "Çocuk") || InStr(t[0], "Cocuk")) {
            tablo := t[0]
            break
        }
    }
    if tablo = "" {
        ; tablo yok: büyük ihtimalle güvenlik kodu yanlış / süresi doldu -> sayfadaki uyarıyı göster
        metin := BtkDuzMetin(temiz)
        hata := RegExMatch(metin, "i)[^\n]*(güvenlik kod|hatal|yanlış|geçersiz|süresi)[^\n]*", &m) ? Trim(m[0]) : "Sonuç alınamadı (güvenlik kodu yanlış olabilir)."
        K["sonuc"].Opt("cC62828"), K["sonuc"].Value := "✖  " hata
        Log("UYARI", "Güvenli İnternet sorgusu sonuç vermedi (" alan "): " hata)
        return
    }
    ; ilk veri satırı (başlık <th> satırı atlanır):  <td>alan adı</td><td>✕ Erişilemez</td><td>✕ Erişilemez</td>
    hucre := []
    pos := 1
    while !hucre.Length && (pos := RegExMatch(tablo, "is)<tr\b[^>]*>(.*?)</tr>", &r, pos)) {
        pos += r.Len
        p2 := 1
        while p2 := RegExMatch(r[1], "is)<td\b[^>]*>(.*?)</td>", &h, p2)
            p2 += h.Len, hucre.Push(h[0])
    }
    ad := hucre.Length ? BtkDuzMetin(hucre[1]) : alan
    aile := hucre.Length >= 2 ? GuvAcikMi(hucre[2]) : ""
    cocuk := hucre.Length >= 3 ? GuvAcikMi(hucre[3]) : ""
    duz := BtkDuzMetin(temiz)
    mesaj := RegExMatch(duz, "i)Bu alan adı[^\n]*", &m) ? Trim(m[0]) : ""

    try {
        GuvResimDosya := GuvResimCiz(ad, aile, cocuk)
        yuk := Round(112 * 548 / 740)
        K["bos"].Visible := false
        K["resim2"].Move(, , 548, yuk)
        K["resim2"].Value := "*w548 *h" yuk " " GuvResimDosya
        K["resim2"].Visible := (AktifSekme = 3 && AdminSorgu = 2)
    } catch as e {
        Log("HATA", "Güvenli İnternet sonuç resmi çizilemedi: " e.Message " (satır " e.Line ")")
        K["bos"].Value := "Sonuç resmi çizilemedi: " e.Message
    }
    if aile == "" || cocuk == "" {
        K["sonuc"].Opt("cE65100"), K["sonuc"].Value := "⚠  " ad "  —  sonuç okunamadı" (mesaj != "" ? ": " mesaj : "")
    } else if !aile && !cocuk {
        K["sonuc"].Opt("cC62828"), K["sonuc"].Value := "⛔  " ad "  —  aile ve çocuk profilinde açılmıyor"
    } else if !aile || !cocuk {
        K["sonuc"].Opt("cE65100"), K["sonuc"].Value := "⚠  " ad "  —  " (aile ? "çocuk" : "aile") " profilinde açılmıyor"
    } else {
        K["sonuc"].Opt("c2E7D32"), K["sonuc"].Value := "✔  " ad "  —  iki profilde de açılıyor"
    }
    Log("BILGI", "Güvenli İnternet sorgusu: " ad " -> aile " (aile == "" ? "?" : aile ? "açık" : "kapalı") ", çocuk " (cocuk == "" ? "?" : cocuk ? "açık" : "kapalı") (mesaj != "" ? "  (" mesaj ")" : ""))
    K["durum"].Value := "Son sorgu: " FormatTime(, "dd.MM.yyyy HH:mm:ss") "   •   «Görüntüyü kopyala» ile yetkiliye gönderebilirsin"
}

; tablo hücresi: erişilebilir mi?  true / false / "" (anlaşılamadı)
GuvAcikMi(hucre) {
    yazi := BtkDuzMetin(hucre)
    if RegExMatch(yazi, "i)erişilemez|erisilemez|engell|kapalı|görüntülenemez")
        return false
    if RegExMatch(yazi, "i)erişilebilir|erisilebilir|erişilir|açık|görüntülenebilir")
        return true
    if RegExMatch(hucre, "i)error|danger|red|times|fa-x|✕|✖|❌")
        return false
    if RegExMatch(hucre, "i)success|green|check|✓|✔")
        return true
    return ""
}

; ---------- guvenlinet sonuç tablosu görünümünde PNG çizer (sitedeki gibi) ----------
;  ┌───────────────────────────── lacivert başlık ─────────────────────────────┐
;  │ Sorgulanan Alan Adı                       Aile Profili     Çocuk Profili   │
;  │ holiganbet7755.com                        ✕ Erişilemez     ✕ Erişilemez    │
;  └────────────────────────────────────────────────────────────────────────────┘
GuvResimCiz(ad, aile, cocuk) {
    W := 740, H := 112
    Ciz(c) {
        LACI := 0x1B365D, BEYAZ := 0xFFFFFF, KOYU := 0x1F2937, HUCRE := 0xF9FAFB
        c.Kutu(1, 1, W - 3, H - 4, 8, BEYAZ, 0xE5E7EB)                 ; kart (ince kenarlık)
        c.Kutu(1, 1, W - 3, 50, 8, LACI)                               ; başlık (üst köşeler yuvarlak)
        c.Kutu(1, 30, W - 3, 21, 1, LACI)                              ; başlığın alt köşeleri düz
        c.Yazi("Sorgulanan Alan Adı", 16, 1, 400, 50, BEYAZ, 15, true, "Segoe UI")
        c.Yazi("Aile Profili", 440, 1, 150, 50, BEYAZ, 15, true, "Segoe UI", 1)
        c.Yazi("Çocuk Profili", 590, 1, 148, 50, BEYAZ, 15, true, "Segoe UI", 1)
        c.Kutu(440, 51, 298, H - 56, 1, HUCRE)                          ; profil hücrelerinin açık gri zemini
        c.Yazi(ad, 16, 51, 420, H - 56, KOYU, 15.5, false, "Segoe UI")
        for i, d in [aile, cocuk] {
            x := 440 + (i - 1) * 150
            yazi := d == "" ? "?  Bilinmiyor" : d ? "✓ Erişilebilir" : "✕ Erişilemez"
            renk := d == "" ? 0x6B7280 : d ? 0x16A34A : 0xE53E3E
            c.Yazi(yazi, x, 51, 150, H - 56, renk, 15, true, "Segoe UI", 1)
        }
    }
    return TibCizim(W, H, Ciz, A_Temp "\guvenlinet_sonuc.png", 0xFFFFFF)
}

GuvResimKopyala() {
    K := GuvK
    if GuvResimDosya = "" || !FileExist(GuvResimDosya) {
        K["durum"].Value := "Önce bir sorgu yap, sonra kopyala."
        return
    }
    K["durum"].Value := PanoyaResim(GuvResimDosya)
}
