; ============================================================
;  sohbet.ahk  -  Uyku modu: "My chats (N)" yazısını EKRAN OKUMADAN bulur
;
;  OCR yerine Windows UI Automation (ekran okuyucuların yolu) ile LiveChat
;  sayfasındaki yazıyı metin olarak alır. %isim% kodundaki yöntemin aynısı.
;  - Konsol / eklenti / Tesseract gerekmez
;  - Ekran ölçeği, monitör, pencerenin yeri önemli değil
;  - Şart: LiveChat sekmesi kendi penceresinde SEÇİLİ sekme olmalı ve pencere
;    simge durumuna küçültülmemeli (başka pencerenin arkasında olabilir)
;
;  Admin › Uyku modu › Ayarlar › "Okuma yöntemi": Sayfadan oku (bu dosya) /
;  Ekran okuma (OCR, uyku\kapatma.py). "Sayfayı test et" sonucu sohbet_test.txt'ye de yazar.
; ============================================================

; LiveChat'in açık olabileceği tarayıcı pencereleri (önce başlığı LiveChat'e benzeyenler)
SohbetPencereleri() {
    uyan := [], diger := []
    for exe in TarayiciExeleri()
        for h in WinGetList("ahk_exe " exe) {
            t := ""
            try t := WinGetTitle("ahk_id " h)
            if t = ""
                continue
            if RegExMatch(t, "i)LiveChat|^(\(\d+\)\s*)?(Chats|Archives|Engage|Automate|Team|Reports|Traffic|Customers|Tickets)\b")
                uyan.Push(h)
            else
                diger.Push(h)
        }
    for h in diger
        uyan.Push(h)
    return uyan
}

; "My chats (N)" -> N   |   bulunamazsa -1 (neden: açıklama, bilgi: test için ayrıntı)
MyChatsOku(&neden := "", &bilgi := "") {
    neden := "", bilgi := ""
    pencereler := SohbetPencereleri()
    if !pencereler.Length {
        neden := "Açık tarayıcı penceresi yok"
        return -1
    }
    try uia := UiaNesnesi()
    catch {
        neden := "Windows UI Automation başlatılamadı"
        return -1
    }
    kucuk := 0
    for h in pencereler {
        try {
            if WinGetMinMax("ahk_id " h) = -1 {          ; simge durumundaki pencerenin sayfası okunamaz
                kucuk++
                continue
            }
        }
        ; Chromium sayfa erişilebilirliğini ancak istenince açar
        try SendMessage(0x3D, 0, 1, "Chrome_RenderWidgetHostHWND1", "ahk_id " h)
        kok := 0
        try ComCall(6, uia, "ptr", h, "ptr*", &kok)                   ; ElementFromHandle
        if !kok
            continue
        n := MyChatsBul(kok, &ayrinti)
        ObjRelease(kok)
        baslik := ""
        try baslik := WinGetTitle("ahk_id " h)
        bilgi .= "Pencere: " baslik "  ->  " (n >= 0 ? n : "bulunamadı") (ayrinti != "" ? "  [" ayrinti "]" : "") "`n"
        if n >= 0
            return n
    }
    neden := kucuk ? "LiveChat penceresi simge durumunda olabilir (küçültme, arkaya al)"
                   : "Sayfada 'My chats' yazısı bulunamadı (LiveChat sekmesi seçili mi?)"
    return -1
}

; sayfada adı "My chats" içeren öğeyi bulur, sayıyı çıkarır
MyChatsBul(kok, &ayrinti := "") {
    uia := UiaNesnesi(), ayrinti := "", sonuc := -1
    v := Buffer(24, 0)
    bstr := DllCall("oleaut32\SysAllocString", "wstr", "My chats", "ptr")
    NumPut("ushort", 8, v, 0), NumPut("ptr", bstr, v, 8)          ; VARIANT (VT_BSTR)
    kosul := 0, dizi := 0
    try {
        ; Name içinde "My chats" geçenler (büyük/küçük harf fark etmez: 1 | parça eşleşme: 2)
        ComCall(24, uia, "int", 30005, "ptr", v, "int", 3, "ptr*", &kosul)   ; CreatePropertyConditionEx
        ComCall(6, kok, "int", 4, "ptr", kosul, "ptr*", &dizi)                ; FindAll(Descendants)
    } catch as e
        ayrinti := "arama hatası: " e.Message
    DllCall("oleaut32\SysFreeString", "ptr", bstr)
    UiaSal(kosul)
    if !dizi
        return -1
    ComCall(3, dizi, "int*", &adet := 0)
    adlar := []
    loop adet {
        ComCall(4, dizi, "int", A_Index - 1, "ptr*", &e := 0)
        ad := Trim(UiaAd(e), " `t`r`n" Chr(160))
        adlar.Push(ad)
        if sonuc < 0 {
            if RegExMatch(ad, "i)my\s*chats\D{0,4}(\d+)", &m)            ; "My chats (2)" / "My chats 2"
                sonuc := Integer(m[1])
            else if RegExMatch(ad, "i)^my\s*chats\s*$")                   ; sayı ayrı öğedeyse: üst öğenin yazıları
                sonuc := MyChatsKomsuSayi(e)
        }
        ObjRelease(e)
    }
    ObjRelease(dizi)
    if adlar.Length
        ayrinti := "bulunan: " Birlestir(adlar, " | ")
    return sonuc
}

; "My chats" yazısının yanındaki "(2)" / "2" sayısı (aynı üst öğenin içinde)
MyChatsKomsuSayi(el) {
    uia := UiaNesnesi(), sonuc := -1
    try {
        ComCall(14, uia, "ptr*", &yurutucu := 0)                         ; get_ControlViewWalker
        ust := el
        loop 2 {                                                         ; en çok 2 üst seviyeye bak
            ComCall(3, yurutucu, "ptr", ust, "ptr*", &yeni := 0)          ; GetParentElement
            if ust != el
                ObjRelease(ust)
            ust := yeni
            if !ust
                break
            for s in UiaTumAdlar(ust) {
                if RegExMatch(s, "i)my\s*chats\D{0,4}(\d+)", &m) || RegExMatch(s, "^\(?\s*(\d{1,2})\s*\)?$", &m) {
                    sonuc := Integer(m[1])
                    break
                }
            }
            if sonuc >= 0
                break
        }
        if ust && ust != el
            ObjRelease(ust)
        ObjRelease(yurutucu)
    }
    return sonuc < 0 ? 0 : sonuc          ; "My chats" var ama sayı yok -> 0 sohbet
}

; bir öğenin altındaki bütün dolu adlar (tip fark etmez)
UiaTumAdlar(el) {
    uia := UiaNesnesi(), liste := []
    try {
        ComCall(21, uia, "ptr*", &kosul := 0)
        ComCall(6, el, "int", 4, "ptr", kosul, "ptr*", &dizi := 0)
        if dizi {
            ComCall(3, dizi, "int*", &n := 0)
            loop Min(n, 60) {
                ComCall(4, dizi, "int", A_Index - 1, "ptr*", &e := 0)
                if (s := Trim(UiaAd(e), " `t`r`n" Chr(160))) != ""
                    liste.Push(s)
                ObjRelease(e)
            }
            ObjRelease(dizi)
        }
        UiaSal(kosul)
    }
    return liste
}

Birlestir(dizi, ayrac) {
    s := ""
    for x in dizi
        s .= (A_Index > 1 ? ayrac : "") SubStr(x, 1, 60)
    return s
}

; ---------- Admin › "Sayfayı test et" ----------
SohbetTesti(*) {
    bas := A_TickCount
    n := MyChatsOku(&neden, &bilgi)
    sure := A_TickCount - bas
    rapor := "Sayfadan okuma testi  —  " FormatTime(, "dd.MM.yyyy HH:mm:ss") "`n"
           . "Sonuç: " (n >= 0 ? "My chats (" n ")" : "BULUNAMADI — " neden) "`n"
           . "Süre: " sure " ms`n`n" bilgi
    if n < 0                                          ; bulunamadıysa: sayfadaki "chat" geçen yazılar (sorunu bulmak için)
        rapor .= "`n--- sayfada 'chat' geçen yazılar ---`n" SohbetTeshis()
    try {
        f := A_ScriptDir "\sohbet_test.txt"
        try FileDelete(f)
        FileAppend(rapor, f, "UTF-8")
    }
    Log("BILGI", "Sayfadan okuma testi: " (n >= 0 ? "My chats (" n ")" : "bulunamadı (" neden ")") " — " sure " ms")
    if n >= 0
        Bildir("Sayfadan okundu ✔", "LiveChat sayfasında  My chats (" n ")  okundu.`nSüre: " sure " ms`n`nUyku modu bu yöntemle ekranı okumadan çalışabilir.", "tamam", "Uyku modu")
    else
        Bildir("Okunamadı", neden "`n`nAyrıntılar sohbet_test.txt dosyasına yazıldı.", "uyari", "Uyku modu")
    if IsSet(AyarK) && IsObject(AyarK) && AyarK.Has("U_Sonuc") {
        AyarK["U_Sonuc"].Opt("c" (n < 0 ? "E65100" : n > 0 ? "C62828" : "2E7D32"))
        AyarK["U_Sonuc"].Value := n >= 0 ? "My chats (" n ") — sayfadan" : "Sayfadan okunamadı"
        AyarK["U_Zaman"].Value := "Saat: " FormatTime(, "HH:mm:ss") "  (" sure " ms)"
        AyarK["U_Metin"].Value := n >= 0 ? "Ekran okunmadan, LiveChat sayfasından" : neden
    }
}

; teşhis: bütün tarayıcı pencerelerinde adı "chat" içeren öğeler
SohbetTeshis() {
    uia := UiaNesnesi(), cikti := ""
    for h in SohbetPencereleri() {
        baslik := ""
        try baslik := WinGetTitle("ahk_id " h)
        cikti .= "[" baslik "]`n"
        try SendMessage(0x3D, 0, 1, "Chrome_RenderWidgetHostHWND1", "ahk_id " h)
        kok := 0
        try ComCall(6, uia, "ptr", h, "ptr*", &kok)
        if !kok
            continue
        v := Buffer(24, 0)
        bstr := DllCall("oleaut32\SysAllocString", "wstr", "chat", "ptr")
        NumPut("ushort", 8, v, 0), NumPut("ptr", bstr, v, 8)
        try {
            ComCall(24, uia, "int", 30005, "ptr", v, "int", 3, "ptr*", &kosul := 0)
            ComCall(6, kok, "int", 4, "ptr", kosul, "ptr*", &dizi := 0)
            if dizi {
                ComCall(3, dizi, "int*", &n := 0)
                loop Min(n, 80) {
                    ComCall(4, dizi, "int", A_Index - 1, "ptr*", &e := 0)
                    cikti .= "   tip " UiaTip(e) "  :  " SubStr(UiaAd(e), 1, 120) "`n"
                    ObjRelease(e)
                }
                ObjRelease(dizi)
            }
            UiaSal(kosul)
        } catch as hata
            cikti .= "   hata: " hata.Message "`n"
        DllCall("oleaut32\SysFreeString", "ptr", bstr)
        ObjRelease(kok)
    }
    return cikti
}
