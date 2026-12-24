; ============================================================
;  tema.ahk  -  Temaya uygun çizim (sadece renk değil, kontrollerin kendisi)
;
;   • Düğmeler      : yuvarlak köşeli, temanın renkleriyle; üzerine gelince / basınca renk değişir,
;                     varsayılan (Enter) düğme vurgu renginde
;   • Onay kutusu / seçenek düğmesi : temaya uygun kutu + işaret (koyu temada beyaz kare kalmaz)
;   • Kaydırıcı (ses, saydamlık)    : zemini temanın rengi
;   • Menü çubuğu (Dosya Düzen …)   : koyu temada koyu
;  Windows'un kendi çizimi yerine NM_CUSTOMDRAW ile çizilir; düğmelerin davranışı (Enter, Tab,
;  kısayol harfleri) aynen kalır. Çizimde bir hata olursa o kontrolü Windows kendisi çizer.
; ============================================================

; mesaj dinleyicileri bir kez kurulur (TemaUygula çağırır)
TemaCizimKur() {
    static kuruldu := false
    if kuruldu
        return
    kuruldu := true
    OnMessage(0x4E, TemaBildirim)        ; WM_NOTIFY -> NM_CUSTOMDRAW (düğme / onay kutusu)
    OnMessage(0x138, TemaStatikRenk)     ; WM_CTLCOLORSTATIC -> kaydırıcı zemini
    OnMessage(0x91, TemaMenuCubugu)      ; WM_UAHDRAWMENU      (menü çubuğu zemini)
    OnMessage(0x92, TemaMenuOgesi)       ; WM_UAHDRAWMENUITEM  (menü çubuğu yazıları)
    OnMessage(0x85, TemaKenarCiz)        ; WM_NCPAINT    (menü çubuğunun altındaki beyaz çizgi)
    OnMessage(0x86, TemaKenarCiz)        ; WM_NCACTIVATE
}

; temalı pencereler (TemaUygula kaydeder). Sadece bunların kontrolleri özel çizilir;
; Windows'un kendi kutuları (MsgBox vb.) olduğu gibi kalır.
TemaPencereleri() {
    static m := Map()
    return m
}
TemaPencereKaydet(hwnd) => TemaPencereleri()[hwnd] := true
TemaliPencereMi(kontrol) {
    kok := DllCall("GetAncestor", "Ptr", kontrol, "UInt", 2, "Ptr")      ; GA_ROOT
    return TemaPencereleri().Has(kok) && TemaSinif(kok) = "AutoHotkeyGUI"
}

; iki rengin karışımı -> GDI rengi (BGR).  oran 0 = a, 1 = b
TemaKarisim(a, b, oran) {
    ra := Integer("0x" SubStr(a, 1, 2)), ga := Integer("0x" SubStr(a, 3, 2)), ba := Integer("0x" SubStr(a, 5, 2))
    rb := Integer("0x" SubStr(b, 1, 2)), gb := Integer("0x" SubStr(b, 3, 2)), bb := Integer("0x" SubStr(b, 5, 2))
    r := Round(ra + (rb - ra) * oran), g := Round(ga + (gb - ga) * oran), bl := Round(ba + (bb - ba) * oran)
    return (bl << 16) | (g << 8) | r
}

; iki rengin karışımı -> "RRGGBB" (Gui Background / c seçenekleri için)
TemaKarisimHex(a, b, oran) {
    bgr := TemaKarisim(a, b, oran)
    return Format("{:02X}{:02X}{:02X}", bgr & 0xFF, (bgr >> 8) & 0xFF, (bgr >> 16) & 0xFF)
}

; bölüm başlıklarının altındaki ince çizgi: rengi temaya göre (TemaUygula boyar)
TemaCizgiler() {
    static m := Map()
    return m
}
TemaCizgi(c) {
    TemaCizgiler()[c.Hwnd] := true
    return c
}

TemaFirca(bgr) {                       ; aynı renk için tek fırça (silinmez, tekrar kullanılır)
    static fircalar := Map()
    if !fircalar.Has(bgr)
        fircalar[bgr] := DllCall("CreateSolidBrush", "UInt", bgr, "Ptr")
    return fircalar[bgr]
}

TemaSinif(h) {
    buf := Buffer(80, 0)
    DllCall("GetClassNameW", "Ptr", h, "Ptr", buf, "Int", 40)
    return StrGet(buf)
}

TemaStil(h) => DllCall(A_PtrSize = 8 ? "GetWindowLongPtrW" : "GetWindowLongW", "Ptr", h, "Int", -16, "Ptr")

; "dugme" / "kutu" / "radyo" / ""  (bizim çizmediğimiz)
TemaDugmeTuru(h) {
    if TemaSinif(h) != "Button"
        return ""
    st := TemaStil(h)
    if st & 0xC0                         ; BS_ICON / BS_BITMAP: resimli düğme, Windows çizsin
        return ""
    tip := st & 0xF
    if st & 0x1000                       ; BS_PUSHLIKE
        return "dugme"
    switch tip {
        case 0, 1: return "dugme"
        case 2, 3, 5, 6: return "kutu"
        case 4, 9: return "radyo"
    }
    return ""
}

; ---------- WM_NOTIFY / NM_CUSTOMDRAW ----------
TemaBildirim(wParam, lParam, msg, hwnd) {
    static bildirildi := false
    p := A_PtrSize
    if NumGet(lParam, p * 2, "Int") != -12                   ; NM_CUSTOMDRAW değil
        return
    kim := NumGet(lParam, 0, "Ptr")
    if !TemaliPencereMi(kim)
        return
    tur := TemaDugmeTuru(kim)
    if tur = ""
        return
    if NumGet(lParam, p = 8 ? 24 : 12, "UInt") != 1          ; sadece CDDS_PREPAINT
        return
    hdc := NumGet(lParam, p = 8 ? 32 : 16, "Ptr")
    ro := p = 8 ? 40 : 20
    l := NumGet(lParam, ro, "Int"), u := NumGet(lParam, ro + 4, "Int")
    r := NumGet(lParam, ro + 8, "Int"), a := NumGet(lParam, ro + 12, "Int")
    durum := NumGet(lParam, p = 8 ? 64 : 40, "UInt")
    try {
        if tur = "dugme"
            TemaDugmeCiz(kim, hdc, l, u, r, a, durum)
        else
            TemaKutuCiz(kim, hdc, l, u, r, a, durum, tur = "radyo")
    } catch as e {
        if !bildirildi {
            bildirildi := true
            try Log("UYARI", "Tema çizimi: " e.Message " (Windows'un kendi çizimi kullanılıyor)")
        }
        return
    }
    return 4                                                    ; CDRF_SKIPDEFAULT: biz çizdik
}

TemaZeminCiz(h, hdc, l, u, r, a) {
    rc := Buffer(16)
    NumPut("Int", l, "Int", u, "Int", r, "Int", a, rc)
    ; üstteki pencerenin zemini (GroupBox çizgileri / renkli zemin bozulmasın)
    if DllCall("uxtheme\DrawThemeParentBackground", "Ptr", h, "Ptr", hdc, "Ptr", rc, "Int") != 0
        DllCall("FillRect", "Ptr", hdc, "Ptr", rc, "Ptr", TemaFirca(HexBGR(AktifTema().arka)))
}

TemaYaziCiz(h, hdc, metin, l, u, r, a, renk, hiza, cokSatir) {
    font := DllCall("SendMessageW", "Ptr", h, "UInt", 0x31, "Ptr", 0, "Ptr", 0, "Ptr")   ; WM_GETFONT
    eski := font ? DllCall("SelectObject", "Ptr", hdc, "Ptr", font, "Ptr") : 0
    DllCall("SetBkMode", "Ptr", hdc, "Int", 1)
    DllCall("SetTextColor", "Ptr", hdc, "UInt", renk)
    rc := Buffer(16)
    gizle := (DllCall("SendMessageW", "Ptr", h, "UInt", 0x129, "Ptr", 0, "Ptr", 0, "Ptr") & 2) ? 0x100000 : 0   ; klavye ipuçları gizliyse & altı çizgisi yok
    if cokSatir {
        ; birden çok satır: önce yüksekliği ölç, dikeyde ortala
        NumPut("Int", l, "Int", u, "Int", r, "Int", a, rc)
        DllCall("DrawTextW", "Ptr", hdc, "Str", metin, "Int", -1, "Ptr", rc, "UInt", 0x10 | 0x400 | hiza | gizle)   ; DT_WORDBREAK|DT_CALCRECT
        yuk := NumGet(rc, 12, "Int") - NumGet(rc, 4, "Int")
        ust := u + Max(0, (a - u - yuk) // 2)
        NumPut("Int", l, "Int", ust, "Int", r, "Int", ust + yuk, rc)
        DllCall("DrawTextW", "Ptr", hdc, "Str", metin, "Int", -1, "Ptr", rc, "UInt", 0x10 | hiza | gizle)
    } else {
        NumPut("Int", l, "Int", u, "Int", r, "Int", a, rc)
        DllCall("DrawTextW", "Ptr", hdc, "Str", metin, "Int", -1, "Ptr", rc, "UInt", 0x4 | 0x20 | 0x8000 | hiza | gizle)  ; VCENTER|SINGLELINE|END_ELLIPSIS
    }
    if eski
        DllCall("SelectObject", "Ptr", hdc, "Ptr", eski)
}

TemaYuvarlak(hdc, l, u, r, a, dolgu, cerceve, yaricap) {
    kalem := DllCall("CreatePen", "Int", 0, "Int", 1, "UInt", cerceve, "Ptr")
    firca := DllCall("CreateSolidBrush", "UInt", dolgu, "Ptr")
    ek := DllCall("SelectObject", "Ptr", hdc, "Ptr", kalem, "Ptr")
    ef := DllCall("SelectObject", "Ptr", hdc, "Ptr", firca, "Ptr")
    DllCall("RoundRect", "Ptr", hdc, "Int", l, "Int", u, "Int", r, "Int", a, "Int", yaricap, "Int", yaricap)
    DllCall("SelectObject", "Ptr", hdc, "Ptr", ek), DllCall("SelectObject", "Ptr", hdc, "Ptr", ef)
    DllCall("DeleteObject", "Ptr", kalem), DllCall("DeleteObject", "Ptr", firca)
}

; ---------- düğme ----------
TemaDugmeCiz(h, hdc, l, u, r, a, durum) {
    static anaDugme := Map()                    ; ilk görüldüğünde "Default" olan düğme = ana düğme (vurgu renkli)
    t := AktifTema()
    st := TemaStil(h)
    if !anaDugme.Has(h)
        anaDugme[h] := (st & 0xF) = 1
    etkin := !(durum & 0x4) && DllCall("IsWindowEnabled", "Ptr", h)
    basili := durum & 0x1, ustunde := durum & 0x40, odak := durum & 0x10
    ana := anaDugme[h]
    acik := t.koyu ? "FFFFFF" : "000000"
    if ana {
        if !etkin
            dolgu := TemaKarisim(t.kutu, t.vurgu, 0.30)
        else if basili
            dolgu := TemaKarisim(t.vurgu, "000000", 0.18)
        else if ustunde
            dolgu := TemaKarisim(t.vurgu, "FFFFFF", 0.14)
        else
            dolgu := HexBGR(t.vurgu)
        cerceve := dolgu
        if !etkin
            yazi := HexBGR(t.soluk)
        else
            yazi := t.koyu ? 0x101010 : 0xFFFFFF
    } else {
        if basili
            dolgu := TemaKarisim(t.kutu, t.vurgu, t.koyu ? 0.30 : 0.22)
        else if ustunde && etkin
            dolgu := TemaKarisim(t.kutu, t.vurgu, t.koyu ? 0.16 : 0.10)
        else
            dolgu := TemaKarisim(t.kutu, acik, t.koyu ? 0.07 : 0.0)
        if (odak || ustunde) && etkin
            cerceve := TemaKarisim(t.kutu, t.vurgu, 0.70)
        else
            cerceve := TemaKarisim(t.kutu, acik, t.koyu ? 0.20 : 0.22)
        yazi := HexBGR(etkin ? t.yazi : t.soluk)
    }
    TemaZeminCiz(h, hdc, l, u, r, a)
    TemaYuvarlak(hdc, l, u, r, a, dolgu, cerceve, 8)
    ; yazı hizası: BS_LEFT / BS_RIGHT
    hiza := (st & 0x300) = 0x100 ? 0 : (st & 0x300) = 0x200 ? 2 : 1          ; DT_LEFT / DT_RIGHT / DT_CENTER
    metin := ""
    try metin := ControlGetText(h)
    kay := basili ? 1 : 0
    bosluk := (r - l) < 100 ? 3 : 10                       ; dar düğmede yazı alt satıra kaymasın
    ; düğme yazısı tek satır (Windows düğmeleri kendiliğinden "çok satırlı" işaretleyebiliyor);
    ; sadece yazıda gerçekten satır sonu varsa çok satırlı çizilir
    TemaYaziCiz(h, hdc, metin, l + bosluk, u + kay, r - bosluk, a + kay, yazi, hiza, InStr(metin, "`n"))
}

; ---------- onay kutusu / seçenek düğmesi ----------
TemaKutuCiz(h, hdc, l, u, r, a, durum, radyo) {
    t := AktifTema()
    st := TemaStil(h)
    secili := DllCall("SendMessageW", "Ptr", h, "UInt", 0xF0, "Ptr", 0, "Ptr", 0, "Ptr")   ; BM_GETCHECK: 1 = işaretli, 2 = belirsiz
    etkin := !(durum & 0x4) && DllCall("IsWindowEnabled", "Ptr", h)
    ustunde := durum & 0x40, basili := durum & 0x1
    acik := t.koyu ? "FFFFFF" : "000000"
    s := Round(16 * A_ScreenDPI / 96)                      ; kutu boyu
    kx := l + 1, ky := u + (a - u - s) // 2
    TemaZeminCiz(h, hdc, l, u, r, a)
    if secili && etkin {
        if basili
            dolgu := TemaKarisim(t.vurgu, "000000", 0.15)
        else if ustunde
            dolgu := TemaKarisim(t.vurgu, "FFFFFF", 0.12)
        else
            dolgu := HexBGR(t.vurgu)
        cerceve := dolgu
    } else {
        dolgu := basili ? TemaKarisim(t.kutu, t.vurgu, 0.25) : TemaKarisim(t.kutu, acik, t.koyu ? 0.06 : 0.0)
        if !etkin
            cerceve := TemaKarisim(t.kutu, acik, 0.18)
        else if ustunde
            cerceve := HexBGR(t.vurgu)
        else
            cerceve := TemaKarisim(t.kutu, acik, t.koyu ? 0.42 : 0.45)
        if secili {                                         ; işaretli ama pasif
            dolgu := TemaKarisim(t.kutu, t.vurgu, 0.35)
            cerceve := dolgu
        }
    }
    isaret := t.koyu ? 0x101010 : 0xFFFFFF
    if radyo {
        kalem := DllCall("CreatePen", "Int", 0, "Int", 1, "UInt", secili ? dolgu : cerceve, "Ptr")
        firca := DllCall("CreateSolidBrush", "UInt", secili ? dolgu : dolgu, "Ptr")
        ek := DllCall("SelectObject", "Ptr", hdc, "Ptr", kalem, "Ptr"), ef := DllCall("SelectObject", "Ptr", hdc, "Ptr", firca, "Ptr")
        DllCall("Ellipse", "Ptr", hdc, "Int", kx, "Int", ky, "Int", kx + s, "Int", ky + s)
        DllCall("SelectObject", "Ptr", hdc, "Ptr", ek), DllCall("SelectObject", "Ptr", hdc, "Ptr", ef)
        DllCall("DeleteObject", "Ptr", kalem), DllCall("DeleteObject", "Ptr", firca)
        if secili {                                          ; ortada nokta
            i := Round(s * 0.30)
            TemaYuvarlak(hdc, kx + i, ky + i, kx + s - i, ky + s - i, isaret, isaret, s)
        }
    } else {
        TemaYuvarlak(hdc, kx, ky, kx + s, ky + s, dolgu, cerceve, Round(5 * A_ScreenDPI / 96))
        if secili = 1 {                                      ; ✓ işareti
            kalem := DllCall("CreatePen", "Int", 0, "Int", Max(2, Round(2 * A_ScreenDPI / 96)), "UInt", isaret, "Ptr")
            ek := DllCall("SelectObject", "Ptr", hdc, "Ptr", kalem, "Ptr")
            nok := Buffer(24)
            NumPut("Int", kx + Round(s * 0.24), "Int", ky + Round(s * 0.52)
                 , "Int", kx + Round(s * 0.43), "Int", ky + Round(s * 0.70)
                 , "Int", kx + Round(s * 0.77), "Int", ky + Round(s * 0.31), nok)
            DllCall("Polyline", "Ptr", hdc, "Ptr", nok, "Int", 3)
            DllCall("SelectObject", "Ptr", hdc, "Ptr", ek), DllCall("DeleteObject", "Ptr", kalem)
        } else if secili = 2 {                               ; belirsiz: kısa çizgi
            i := Round(s * 0.28), m := ky + s // 2
            TemaYuvarlak(hdc, kx + i, m - 1, kx + s - i, m + 1, isaret, isaret, 2)
        }
    }
    metin := ""
    try metin := ControlGetText(h)
    TemaYaziCiz(h, hdc, metin, kx + s + Round(7 * A_ScreenDPI / 96), u, r, a
        , HexBGR(etkin ? t.yazi : t.soluk), 0, (st & 0x2000) || InStr(metin, "`n"))
}

; ---------- kaydırıcı zemini ----------
TemaStatikRenk(wParam, lParam, msg, hwnd) {
    if TemaSinif(lParam) != "msctls_trackbar32" || !TemaliPencereMi(lParam)
        return
    renk := HexBGR(AktifTema().arka)
    DllCall("SetBkColor", "Ptr", wParam, "UInt", renk)
    return TemaFirca(renk)
}

; ---------- menü çubuğu (sadece koyu temada) ----------
TemaMenuZemini(t) => TemaKarisim(t.arka, "FFFFFF", 0.03)

TemaMenuCubuguAlani(hwnd, &l, &u, &r, &a) {
    p := A_PtrSize
    mbi := Buffer(p = 8 ? 48 : 32, 0)
    NumPut("UInt", mbi.Size, mbi)
    if !DllCall("GetMenuBarInfo", "Ptr", hwnd, "Int", -3, "Int", 0, "Ptr", mbi)   ; OBJID_MENU
        return false
    wr := Buffer(16)
    DllCall("GetWindowRect", "Ptr", hwnd, "Ptr", wr)
    ox := NumGet(wr, 0, "Int"), oy := NumGet(wr, 4, "Int")
    l := NumGet(mbi, 4, "Int") - ox, u := NumGet(mbi, 8, "Int") - oy
    r := NumGet(mbi, 12, "Int") - ox, a := NumGet(mbi, 16, "Int") - oy
    return true
}

TemaMenuCubugu(wParam, lParam, msg, hwnd) {
    t := AktifTema()
    if !t.koyu || !DllCall("GetMenu", "Ptr", hwnd, "Ptr")
        return
    try {
        hdc := NumGet(lParam, A_PtrSize, "Ptr")                 ; UAHMENU.hdc
        if !TemaMenuCubuguAlani(hwnd, &l, &u, &r, &a)
            return
        rc := Buffer(16)
        NumPut("Int", l, "Int", u, "Int", r, "Int", a, rc)
        DllCall("FillRect", "Ptr", hdc, "Ptr", rc, "Ptr", TemaFirca(TemaMenuZemini(t)))
    } catch
        return
    return 1
}

TemaMenuOgesi(wParam, lParam, msg, hwnd) {
    t := AktifTema()
    if !t.koyu || !DllCall("GetMenu", "Ptr", hwnd, "Ptr")
        return
    try {
        p := A_PtrSize
        durum := NumGet(lParam, 16, "UInt")                      ; DRAWITEMSTRUCT.itemState
        hdc := NumGet(lParam, p = 8 ? 32 : 24, "Ptr")
        ro := p = 8 ? 40 : 28
        rc := Buffer(16)
        DllCall("RtlMoveMemory", "Ptr", rc, "Ptr", lParam + ro, "UPtr", 16)
        hmenu := NumGet(lParam, p = 8 ? 64 : 48, "Ptr")          ; UAHMENU.hmenu
        poz := NumGet(lParam, p = 8 ? 88 : 60, "Int")            ; UAHMENUITEM.iPosition
        buf := Buffer(512, 0)
        DllCall("GetMenuStringW", "Ptr", hmenu, "UInt", poz, "Ptr", buf, "Int", 255, "UInt", 0x400)
        if durum & 0x1                                           ; açık (seçili)
            zemin := TemaKarisim(t.kutu, t.vurgu, 0.35)
        else if durum & 0x40                                     ; üzerinde
            zemin := TemaKarisim(t.kutu, "FFFFFF", 0.10)
        else
            zemin := TemaMenuZemini(t)
        DllCall("FillRect", "Ptr", hdc, "Ptr", rc, "Ptr", TemaFirca(zemin))
        DllCall("SetBkMode", "Ptr", hdc, "Int", 1)
        DllCall("SetTextColor", "Ptr", hdc, "UInt", HexBGR((durum & 0x6) ? t.soluk : t.yazi))
        DllCall("DrawTextW", "Ptr", hdc, "Ptr", buf, "Int", -1, "Ptr", rc
            , "UInt", 0x1 | 0x4 | 0x20 | ((durum & 0x100) ? 0x100000 : 0))
    } catch
        return
    return 1
}

; menü çubuğunun altında Windows'un çizdiği 1 piksellik açık çizgiyi temanın rengiyle örter
TemaKenarCiz(wParam, lParam, msg, hwnd) {
    t := AktifTema()
    if !t.koyu || !DllCall("GetMenu", "Ptr", hwnd, "Ptr")
        return
    sonuc := DllCall("DefWindowProcW", "Ptr", hwnd, "UInt", msg, "Ptr", wParam, "Ptr", lParam, "Ptr")
    try {
        if TemaMenuCubuguAlani(hwnd, &l, &u, &r, &a) {
            hdc := DllCall("GetWindowDC", "Ptr", hwnd, "Ptr")
            rc := Buffer(16)
            NumPut("Int", l, "Int", a, "Int", r, "Int", a + 1, rc)
            DllCall("FillRect", "Ptr", hdc, "Ptr", rc, "Ptr", TemaFirca(TemaMenuZemini(t)))
            DllCall("ReleaseDC", "Ptr", hwnd, "Ptr", hdc)
        }
    }
    return sonuc
}

; ---------- temalı yazı kutusu (InputBox yerine) ----------
; InputBox ile aynı sonucu verir: {Result: "OK" / "Cancel", Value: yazılan}
TemaliGiris(mesaj, baslik, varsayilan := "", gen := 400) {
    sonuc := {Result: "Cancel", Value: ""}
    g := Gui("+AlwaysOnTop -MinimizeBox", baslik)
    g.MarginX := 18, g.MarginY := 16
    g.SetFont("s10", "Segoe UI")
    g.Add("Text", "w" gen, mesaj)
    g.SetFont("s11")
    ed := g.Add("Edit", "w" gen " y+10 h30", varsayilan)
    g.SetFont("s10 bold")
    tm := g.Add("Button", "x" (gen - 194) " y+16 w104 h32 Default", "Tamam")
    g.SetFont("s10 norm")
    ip := g.Add("Button", "x+8 w104 h32", "İptal")
    tamam(*) {
        sonuc.Result := "OK"
        sonuc.Value := ed.Value
        g.Destroy()
    }
    tm.OnEvent("Click", tamam)
    ip.OnEvent("Click", (*) => g.Destroy())
    g.OnEvent("Escape", (*) => g.Destroy())
    g.OnEvent("Close", (*) => g.Destroy())
    TemaUygula(g)
    try PencereSimgesi(g)
    hwnd := g.Hwnd
    EkrandaGoster(g, "AutoSize")
    try WinActivate("ahk_id " hwnd)
    ed.Focus()
    SendMessage(0xB1, 0, -1, ed)                  ; EM_SETSEL: hazır yazının tamamı seçili
    WinWaitClose("ahk_id " hwnd)
    return sonuc
}

; ---------- durum çubuğu (pencerenin en altı) ----------
; Windows'un durum çubuğu koyu temada açık renkli kalıyor, üstünde de açık bir çizgi çiziyordu.
; Yerine temaya uyan sade bir şerit: ince çizgi + yazı. SB.SetText(...) aynen çalışır.
TemaDurumYazilari() {
    static m := Map()
    return m
}
; (sınıf yerine fonksiyon: bu dosya programın başlangıç bölümünden sonra eklendiği için)
TemaDurumCubugu(g) {
    cizgi := TemaCizgi(g.Add("Text", "x0 y0 w10 h1"))
    g.SetFont("s9")
    yazi := g.Add("Text", "x0 y0 w10 h24 0x200 0x4000 0x80", "")   ; dikey orta, uzunsa "…", & olduğu gibi
    g.SetFont("s10")
    TemaDurumYazilari()[yazi.Hwnd] := true
    o := {}
    o.DefineProp("SetText", {Call: (this, metin, *) => (yazi.Value := metin)})
    o.DefineProp("SetParts", {Call: (*) => ""})
    o.DefineProp("Yerlestir", {Call: (this, w, h) => (cizgi.Move(0, h - 25, w, 1), yazi.Move(0, h - 24, w, 24))})
    return o
}

; ---------- çerçeveli bölümler (GroupBox) ----------
; Windows'un çerçevesi (koyu temada beyaz çizgiler) yerine sade başlık:
;     Başlık  ─────────────────────
; vurgu renginde kalın başlık + yanında temaya uygun ince çizgi. Kontrolün kendisi, yeri ve
; görünürlüğü aynı kalır; sadece Windows'un çizimi yerine bu çizilir (pencere alt sınıflama).
TemaGrupKur(h) {
    static kurulanlar := Map(), geri := 0
    if kurulanlar.Has(h)
        return
    if !geri
        geri := CallbackCreate(TemaGrupProc, "F", 6)
    if DllCall("comctl32\SetWindowSubclass", "Ptr", h, "Ptr", geri, "UPtr", 0x4B53, "UPtr", 0)
        kurulanlar[h] := true
}

TemaGrupProc(hwnd, msg, wParam, lParam, id, veri) {
    if msg = 0x14                                        ; WM_ERASEBKGND: zemin silme (içerik üstteki kontrollerin)
        return 1
    if msg = 0xF {                                       ; WM_PAINT
        try {
            TemaGrupCiz(hwnd)
            return 0
        }
    }
    return DllCall("comctl32\DefSubclassProc", "Ptr", hwnd, "UInt", msg, "Ptr", wParam, "Ptr", lParam, "Ptr")
}

TemaGrupCiz(hwnd) {
    t := AktifTema()
    ps := Buffer(A_PtrSize = 8 ? 72 : 64, 0)
    hdc := DllCall("BeginPaint", "Ptr", hwnd, "Ptr", ps, "Ptr")
    try {
        rc := Buffer(16, 0)
        DllCall("GetClientRect", "Ptr", hwnd, "Ptr", rc)
        w := NumGet(rc, 8, "Int")
        font := DllCall("SendMessageW", "Ptr", hwnd, "UInt", 0x31, "Ptr", 0, "Ptr", 0, "Ptr")
        eski := font ? DllCall("SelectObject", "Ptr", hdc, "Ptr", font, "Ptr") : 0
        metin := ""
        try metin := ControlGetText(hwnd)
        boy := Buffer(8, 0)
        DllCall("GetTextExtentPoint32W", "Ptr", hdc, "Str", metin = "" ? "A" : metin, "Int", metin = "" ? 1 : StrLen(metin), "Ptr", boy)
        yw := metin = "" ? 0 : NumGet(boy, 0, "Int"), yh := NumGet(boy, 4, "Int")
        ; başlık şeridinin zemini (eski çerçeve / yazı kalmasın)
        bant := Buffer(16)
        NumPut("Int", 0, "Int", 0, "Int", w, "Int", yh + 2, bant)
        if DllCall("uxtheme\DrawThemeParentBackground", "Ptr", hwnd, "Ptr", hdc, "Ptr", bant, "Int") != 0
            DllCall("FillRect", "Ptr", hdc, "Ptr", bant, "Ptr", TemaFirca(HexBGR(t.arka)))
        ; başlık
        if metin != "" {
            DllCall("SetBkMode", "Ptr", hdc, "Int", 1)
            DllCall("SetTextColor", "Ptr", hdc, "UInt", HexBGR(t.vurgu))
            yr := Buffer(16)
            NumPut("Int", 2, "Int", 0, "Int", w, "Int", yh + 2, yr)
            DllCall("DrawTextW", "Ptr", hdc, "Str", metin, "Int", -1, "Ptr", yr, "UInt", 0x20 | 0x800 | 0x8000)
        }
        ; başlığın yanından sağa ince çizgi
        cx := metin = "" ? 0 : yw + 12, cy := yh // 2 + 1
        if cx < w {
            cz := Buffer(16)
            NumPut("Int", cx, "Int", cy, "Int", w, "Int", cy + 1, cz)
            DllCall("FillRect", "Ptr", hdc, "Ptr", cz, "Ptr", TemaFirca(TemaKarisim(t.arka, t.soluk, t.koyu ? 0.38 : 0.30)))
        }
        if eski
            DllCall("SelectObject", "Ptr", hdc, "Ptr", eski)
    }
    DllCall("EndPaint", "Ptr", hwnd, "Ptr", ps)
}
