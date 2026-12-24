; ============================================================
;  oneri.ahk  -  "Kayıp yaşayan üyeler için" öneri sistemi
;
;  Win+X menüsünün en üstündeki "🎯 Kayıp yaşayan üyeler için" satırına basınca:
;    1) LiveChat'te açık sohbetin (canlı ya da arşiv) mesajları okunur
;       (⏱ sayaç kodu tarayıcıda Ctrl+Alt+Shift+O ile okuyup panoya koyar, program alır,
;        panonun eski hâli geri konur — konsol açılmaz, hiçbir yere gönderilmez)
;    2) Win+X'in ilk bölümündeki (ilk ayraç çizgisine kadar) kayıp metinleri, üyenin yazdıklarına
;       göre puanlanır: aynı kelimeler + konunun kelime dosyasındaki (ör. 'kayıp öneri kelimeleri.txt') anlam eşleştirmeleri
;    3) Bu sohbette ZATEN GÖNDERİLMİŞ metinler önerilmez (sohbetteki senin mesajlarınla
;       karşılaştırılır + öneri penceresinden yapıştırdıkların hatırlanır)
;    4) Pencerede en uygun metin seçili gelir: Enter / çift tık = yapıştır, Esc = kapat
; ============================================================

; (bu dosya programın başlangıç bölümünden SONRA eklendiği için global atama yerine fonksiyon kullanılır)
; klasor: sadece bu klasördeki mesajlar önerilir ("" = grubun ilk ayraç çizgisine kadarki tüm mesajlar)
; kelimeDosyasi: o konunun kelime eşleştirmeleri (program klasöründe) — her konu kendi dosyasını kullanır
; temel: hiçbir kelime tutmasa da sıralamayı yönlendiren kelimeler   paraKayip: para tutarı = kayıp sayılsın
; Yeni bir konu eklemek için bu listeye bir satır daha eklenir (ör. başka grup / klasör / dosya).
OneriTanim() => [
    {grup: "Win+X", baslik: "🎯   Kayıp yaşayan üyeler için   (öneri)", klasor: "yeni kayıp"
        , kelimeDosyasi: "kayıp öneri kelimeleri.txt"
        , temel: "kayıplarınızın üzdüğünü yorduğunu zorladığını anlıyorum", paraKayip: true}
]
OneriKelimeYolu(tanim) => A_ScriptDir "\" tanim.kelimeDosyasi
OneriKullanilanlar() {                  ; sohbet kimliği -> Map(metin -> true)
    static m := Map()
    return m
}

; MenuGoster çağırır: grubun öneri tanımı varsa menünün en üstüne kalın bir satır + ayraç ekler
OneriMenuyeEkle(kok, g, hedef) {
    for t in OneriTanim() {
        if t.grup != g.ad
            continue
        kok.m.Add(t.baslik, OneriBaslat.Bind(g, hedef, t))
        try kok.m.Default := t.baslik          ; kalın görünsün (düğme gibi)
        kok.m.Add()
        kok.poz += 2
        kok.sonSep := true
        return
    }
}

OneriBaslat(g, hedef, tanim, *) {
    ToolTip(, , , 20)
    pencere := UyeTarayiciBul(hedef)
    if !pencere {
        Bildir("LiveChat bulunamadı", "Tarayıcıda LiveChat'i açıp üyenin sohbetine tıkla, sonra tekrar dene.", "uyari", "Öneri")
        return
    }
    notu := OneriNotSor()                  ; isteğe bağlı: "kaybediyor, müdahale olduğunu düşünüyor" gibi
    if notu = "`a"                          ; Esc / kapat = vazgeç
        return
    sohbet := OneriSohbetOku(pencere)
    if !IsObject(sohbet)
        return
    sohbet.not := notu
    sohbet.tanim := tanim
    eski := A_ScriptDir "\oneri_kelimeler.txt"               ; eski adlı dosya (artık konuya göre adlandırılıyor)
    if FileExist(eski) && FileExist(OneriKelimeYolu(tanim))
        try {
            FileRecycle(eski)
            Log("BILGI", "Eski oneri_kelimeler.txt Geri Dönüşüm Kutusu'na taşındı (yerine: " tanim.kelimeDosyasi ")")
        }
    havuz := OneriHavuzu(g, tanim)
    if !havuz.Length {
        Bildir("Metin bulunamadı", g.ad " menüsünde" (tanim.klasor != "" ? " '" tanim.klasor "' klasöründe" : "") " önerilecek metin yok.", "uyari", "Öneri")
        return
    }
    OneriPuanla(havuz, sohbet)
    OneriPenceresi(havuz, sohbet, pencere, tanim)
}

; ---------- 0) isteğe bağlı not kutusu ----------
; döner: yazılan not ("" = boş geçildi), "`a" = vazgeçildi
OneriNotSor() {
    sonuc := {v: "`a"}                  ; nesne: iç fonksiyon değiştirebilsin
    ng := Gui("+AlwaysOnTop -MinimizeBox", "Kayıp yaşayan üyeler için — öneri")
    ng.SetFont("s10", "Segoe UI")
    ng.SetFont("s11 bold")
    ng.Add("Text", "x16 y12 w460", "🎯  Üyenin durumu  (isteğe bağlı)")
    ng.SetFont("s9 norm")
    TemaSoluk(ng.Add("Text", "x16 y+4 w460", "Kısaca yaz, sohbetle birlikte değerlendirilir. Boş bırakırsan sadece sohbete bakılır.`nÖrnek: kaybediyor, müdahale olduğunu düşünüyor"))
    ng.SetFont("s11")
    ed := ng.Add("Edit", "x16 y+8 w460 h30")
    ng.SetFont("s10 bold")
    bt := ng.Add("Button", "x236 y+12 w128 h32 Default", "Devam  (Enter)")
    ng.SetFont("s10 norm")
    vz := ng.Add("Button", "x+8 w104 h32", "Vazgeç  (Esc)")
    tamam(*) {
        sonuc.v := Trim(ed.Value)
        ng.Destroy()
    }
    bt.OnEvent("Click", tamam)
    vz.OnEvent("Click", (*) => ng.Destroy())
    ng.OnEvent("Escape", (*) => ng.Destroy())
    ng.OnEvent("Close", (*) => ng.Destroy())
    TemaUygula(ng)
    try PencereSimgesi(ng)
    hwnd := ng.Hwnd
    EkrandaGoster(ng, "w492")
    WinActivate("ahk_id " hwnd)
    ed.Focus()
    WinWaitClose("ahk_id " hwnd)
    return sonuc.v
}

; ---------- 1) açık sohbeti oku (sayaç kodu -> pano) ----------
OneriSohbetOku(pencere) {
    static GEREKEN := 4.5
    ; sayaç kodu sekme başlığının sonuna "⏱4.4" gibi sürümünü yazar
    baslik := ""
    try baslik := WinGetTitle("ahk_id " pencere)
    if !RegExMatch(baslik, "⏱(\d+\.\d+)", &sm) {
        Bildir("Sayaç bu sekmede yüklü değil", "Tarayıcıda öndeki sekmede ⏱ sayaç kodu çalışmıyor.`n`n• LiveChat sekmesinin açık (önde) olduğundan emin ol`n• Sayfayı yenilediysen ⏱ ile sayacı tekrar yükle`n`n(Sekme başlığı: " baslik ")", "uyari", "Öneri")
        return ""
    }
    if Number(sm[1]) < GEREKEN {
        Bildir("Sayacın eski sürümü çalışıyor", "Sekmede sayacın " sm[1] " sürümü çalışıyor, öneri için " GEREKEN " gerekli.`n`nLiveChat sayfasını yenile (F5), sonra ⏱ ile sayacı tekrar yükle.", "uyari", "Öneri")
        return ""
    }
    eski := ClipboardAll()
    cikti := ""
    try {
        A_Clipboard := ""
        WinActivate("ahk_id " pencere)
        if !WinWaitActive("ahk_id " pencere, , 2)
            throw Error("Tarayıcı öne getirilemedi")
        TuslariBekle()
        KeyWait("Enter", "T1")                 ; not kutusundaki Enter bırakılsın
        Sleep(120)
        basla := A_Now
        Send("^!+o")
        bitis := A_TickCount + 3500
        while A_TickCount < bitis {
            Sleep(100)
            t := ""
            try t := A_Clipboard
            if SubStr(t, 1, 12) = "KS_SOHBET_V1" {
                cikti := t
                break
            }
            ; pano olmazsa sayaç kodu İndirilenler'e ks_sohbet_*.txt kaydeder
            Loop Files IndirilenlerKlasoru() "\ks_sohbet_*.txt" {
                if DateDiff(A_LoopFileTimeModified, basla, "Seconds") < -2
                    continue
                Sleep(200)
                try t := FileRead(A_LoopFileFullPath, "UTF-8")
                try FileDelete(A_LoopFileFullPath)
                if SubStr(t, 1, 12) = "KS_SOHBET_V1"
                    cikti := t
            }
            if cikti != ""
                break
        }
    } catch as e
        Log("HATA", "Öneri: sohbet okunamadı: " e.Message)
    A_Clipboard := eski
    if cikti = "" {
        Log("UYARI", "Öneri: sayaç (" sm[1] ") cevap vermedi. Başlık: " baslik)
        Bildir("Sohbet okunamadı", "Sayaç yüklü ama sohbeti okuyamadı.`n`n• LiveChat'te ortada sohbetin (mesajların) açık olduğundan emin ol`n• Okuma sırasında klavyeye / fareye dokunma`n• Olmazsa sayfayı yenileyip (F5) ⏱ ile tekrar yükle", "uyari", "Öneri")
        return ""
    }
    s := {kimlik: "", uye: "", uyeMesaj: [], benim: [], hata: ""}
    for satir in StrSplit(StrReplace(cikti, "`r"), "`n") {
        p := StrSplit(satir, "`t", , 4)
        if p.Length >= 2 && p[1] = "kimlik"
            s.kimlik := p[2]
        else if p.Length >= 2 && p[1] = "uye"
            s.uye := p[2]
        else if p.Length >= 2 && p[1] = "hata"
            s.hata := p[2]
        else if p.Length = 4 && p[1] = "m" {
            yazi := StrReplace(p[4], "\n", "`n")
            if p[2] = "ÜYE" {
                if !InStr(yazi, "Kullanıcı Adınız") && !InStr(yazi, "destek almak istediğiniz konu")   ; açılış formu
                    s.uyeMesaj.Push(yazi)
            } else if p[2] = "SEN"
                s.benim.Push(yazi)
        }
    }
    if s.kimlik = ""
        s.kimlik := s.uye
    if !s.uyeMesaj.Length {
        Bildir("Üye mesajı yok", "Açık sohbette üyenin yazdığı bir mesaj bulunamadı" (s.hata != "" ? " (" s.hata ")" : "") ".`nLiveChat'te sohbete tıklayıp tekrar dene.", "uyari", "Öneri")
        return ""
    }
    return s
}

; ---------- 2) aday metinler: tanımdaki klasörün mesajları (klasör yoksa ilk ayraç çizgisine kadar olanlar) ----------
OneriHavuzu(g, tanim) {
    havuz := []
    klasor := tanim.HasOwnProp("klasor") ? Trim(tanim.klasor) : ""
    for o in g.ogeler {
        if klasor != "" {
            if o.sep
                continue
            yol := StrSplit(o.etiket, "/")
            if yol.Length < 2 || Trim(yol[1]) != klasor
                continue
        } else if o.sep {
            if o.etiket = ""           ; ana menüdeki ilk ayraç = kayıp bölümü bitti
                break
            continue
        }
        k := OneriKelimeler(o.metin)
        if k.Length < 3
            continue
        havuz.Push({metin: o.metin, etiket: o.etiket, kelimeler: k, kume: OneriKume(k), puan: 0, kullanildi: false, sira: havuz.Length + 1})
    }
    return havuz
}

; ---------- 3) puanlama ----------
OneriPuanla(havuz, sohbet) {
    ; kelimenin seçiciliği: az metinde geçen kelime daha değerli
    df := Map()
    for a in havuz
        for k, _ in a.kume
            df[k] := (df.Has(k) ? df[k] : 0) + 1
    N := havuz.Length
    ; üyenin kelimeleri: son mesajlar daha ağır
    uye := Map()
    n := sohbet.uyeMesaj.Length
    Loop Min(n, 8) {
        i := n - A_Index + 1, w := 1 / (1 + 0.35 * (A_Index - 1))
        for k in OneriKelimeler(sohbet.uyeMesaj[i])
            if !uye.Has(k) || uye[k] < w
                uye[k] := w
    }
    ; senin yazdığın not (isteğe bağlı): üyenin son mesajından da ağır basar
    if sohbet.HasOwnProp("not") && Trim(sohbet.not) != "" {
        for k in OneriKelimeler(sohbet.not)
            if !uye.Has(k) || uye[k] < 1.5
                uye[k] := 1.5
        if sohbet.tanim.paraKayip && RegExMatch(sohbet.not, "i)\d+\s*(k|bin|milyon|tl|₺|lira)(?![a-zçğıöşü])|\d{3,}")
            for k in OneriKelimeler("kayıp kaybı kayıplarınız kaybetmek üzdüğünü")
                if !uye.Has(k) || uye[k] < 1.2
                    uye[k] := 1.2
    }
    ; para tutarı yazdıysa (50K, 5 bin, 2000 TL ...) = kayıptan bahsediyor
    Loop (sohbet.tanim.paraKayip ? Min(n, 8) : 0) {
        i := n - A_Index + 1, w := 1 / (1 + 0.35 * (A_Index - 1))
        if RegExMatch(sohbet.uyeMesaj[i], "i)\d+\s*(k|bin|milyon|tl|₺|lira)(?![a-zçğıöşü])|\d{3,}")
            for k in OneriKelimeler("kayıp kaybı kayıplarınız kaybetmek üzdüğünü")
                if !uye.Has(k) || uye[k] < w * 0.8
                    uye[k] := w * 0.8
    }
    ; anlam eşleştirmeleri (konunun kelime dosyası, ör. kayıp öneri kelimeleri.txt)
    for kural in OneriKurallari(OneriKelimeYolu(sohbet.tanim)) {
        enIyi := 0
        for grup in kural.sol {
            w := 1
            for k in grup {
                if !uye.Has(k) {
                    w := 0
                    break
                }
                w := Min(w, uye[k])
            }
            enIyi := Max(enIyi, w)
        }
        if enIyi > 0
            for k in kural.sag
                if !uye.Has(k) || uye[k] < enIyi * 0.8
                    uye[k] := enIyi * 0.8
    }
    ; hiçbir kelime tutmasa da sıralama anlamlı olsun (ör. bu buton zaten kayıp yaşayan üye için)
    for k in OneriKelimeler(sohbet.tanim.HasOwnProp("temel") ? sohbet.tanim.temel : "")
        if !uye.Has(k)
            uye[k] := 0.15
    for a in havuz {
        p := 0
        for k, _ in a.kume
            if uye.Has(k)
                p += uye[k] * Ln((N + 1) / (df[k] + 0.5))
        a.puan := p / Sqrt(a.kume.Count)
    }
    ; bu sohbette zaten gönderilmiş mi?
    kayit := OneriKullanilanlar().Has(sohbet.kimlik) ? OneriKullanilanlar()[sohbet.kimlik] : Map()
    benim := []
    for m in sohbet.benim
        benim.Push(OneriKume(OneriKelimeler(m)))
    sohbet.uyeAgirlik := uye, sohbet.benimKume := benim      ; birleştirilmiş öneri de kullanır
    for a in havuz {
        if kayit.Has(a.metin) {
            a.kullanildi := true
            continue
        }
        for b in benim {
            ortak := 0
            for k, _ in a.kume
                if b.Has(k)
                    ortak++
            if ortak / a.kume.Count >= 0.6 {
                a.kullanildi := true
                break
            }
        }
    }
}

; ---------- 3b) BİRLEŞTİRİLMİŞ ÖNERİ ----------
; Klasördeki metinler cümlelere bölünür; üyenin durumuna en uygun
;   1 anlayış cümlesi (görüyorum / anlıyorum ...) + 1-2 bilgi cümlesi + 1 önemseme / kapanış cümlesi
; seçilip tek mesaj yapılır. Yeni cümle UYDURULMAZ: hepsi senin metinlerinden alınır.
; Bu sohbette zaten gönderilmiş cümleler kullanılmaz.
OneriBirlesik(havuz, sohbet) {
    ANAF := "^(Bunu|Bu nedenle|Bu yüzden|Bu sayede|Ayrıca)[\s,]"
    KAP := "i)kendinize iyi bak|önemsediğim|ara verm|mola|huzurunuz|teşekkür|buradayız|zaman ayırman|yıpratma|iyi olmanız|en önemli şey"
    EMP := "i)görüyorum|anlıyorum|hissediyorum|biliyorum|istemem\."
    VEDA := "i)teşekkür ederim|buradayız"
    if !sohbet.HasOwnProp("uyeAgirlik")
        return ""
    ; cümle birimleri
    B := []
    for si, a in havuz {
        duz := RegExReplace(Trim(a.metin), "\s*\R\s*", " ")
        cumleler := StrSplit(RegExReplace(duz, "([.!?])\s+", "$1`n"), "`n")
        birim := [], bekleyen := ""
        for c in cumleler {
            c := Trim(c)
            if c = ""
                continue
            if bekleyen != ""
                c := bekleyen " " c, bekleyen := ""
            if StrLen(c) < 60 && SubStr(c, -8) = "isterim." {     ; "Size açık bir bilgi vermek isterim." -> sonraki cümleyle birlikte
                bekleyen := c
                continue
            }
            if RegExMatch(c, ANAF) && birim.Length {             ; "Bunu ..." önceki cümleye bağlı
                birim[birim.Length] .= " " c
                continue
            }
            birim.Push(c)
        }
        if bekleyen != "" {
            if birim.Length
                birim[birim.Length] .= " " bekleyen
            else
                birim.Push(bekleyen)
        }
        for t in birim {
            if RegExMatch(t, ANAF)
                continue
            tur := RegExMatch(t, KAP) ? "kap" : RegExMatch(t, EMP) ? "emp" : "bil"
            k := OneriKume(OneriKelimeler(t))
            if k.Count
                B.Push({t: t, src: si, tur: tur, kume: k, p: 0, kul: false})
        }
    }
    if !B.Length
        return ""
    ; puan (cümleler arasında seçicilik) + bu sohbette kullanılmış mı
    df := Map()
    for b in B
        for k, _ in b.kume
            df[k] := (df.Has(k) ? df[k] : 0) + 1
    N := B.Length, uye := sohbet.uyeAgirlik
    for b in B {
        p := 0
        for k, _ in b.kume
            if uye.Has(k)
                p += uye[k] * Ln((N + 1) / (df[k] + 0.5))
        b.p := p / Sqrt(b.kume.Count)
        for m in sohbet.benimKume {
            ortak := 0
            for k, _ in b.kume
                if m.Has(k)
                    ortak++
            if ortak / b.kume.Count >= 0.6 {
                b.kul := true
                break
            }
        }
    }
    tesekkurVar := uye.Has("teşek")
    sec := [], onceki := Map()           ; onceki: önceki birleşimlerde kullanılan cümle -> kaç kez
    enIyi(tur) {
        en := "", enP := -1
        for b in B {
            if b.tur != tur || b.kul
                continue
            if RegExMatch(b.t, VEDA) && !tesekkurVar      ; "teşekkür ederim / buradayız" sadece vedalaşırken
                continue
            atla := false, ayniKaynak := false
            for s in sec {
                if s.src = b.src
                    ayniKaynak := true
                if InStr(s.t, "%isim%") && InStr(b.t, "%isim%")              ; bir mesajda isim en fazla bir kez
                    atla := true
                ortak := 0
                for k, _ in b.kume
                    if s.kume.Has(k)
                        ortak++
                if ortak / Min(b.kume.Count, s.kume.Count) >= 0.4      ; aynı şeyi ikinci kez söylemesin
                    atla := true
            }
            if atla
                continue
            p := b.p * (ayniKaynak ? 0.6 : 1)                             ; farklı metinlerden seçmeyi tercih et
            if onceki.Has(b)
                p *= 0.35 ** onceki[b]                                     ; diğer birleşimler farklı cümleler kullansın
            if p > enP
                en := b, enP := p
        }
        return en
    }
    ; 3 farklı birleşim: her yenisinde öncekilerde kullanılan cümleler geri planda kalır
    sonuc := [], gorulen := Map()
    Loop 3 {
        sec := []
        if (e := enIyi("emp"))
            sec.Push(e)
        if (b1 := enIyi("bil"))
            sec.Push(b1)
        if b1 && (b2 := enIyi("bil")) && b2.p >= 0.6 * b1.p && StrLen(b1.t) + StrLen(b2.t) < 330
            sec.Push(b2)
        if (kp := enIyi("kap"))
            sec.Push(kp)
        metin := ""
        for s in sec {
            metin .= (metin = "" ? "" : " ") s.t
            onceki[s] := (onceki.Has(s) ? onceki[s] : 0) + 1
        }
        if metin != "" && !gorulen.Has(metin) {
            gorulen[metin] := true
            sonuc.Push(metin)
        }
    }
    return sonuc
}

; Türkçe küçük harf + noktalama temizliği + sık kelimeler çıkarılır; her kelimenin ilk 5 harfi alınır
OneriKelimeler(metin) {
    static durak := OneriDurakKelimeler()
    metin := RegExReplace(metin, "%[^%\s]*%", " ")
    metin := StrLower(StrReplace(StrReplace(metin, "İ", "i"), "I", "ı"))
    sonuc := []
    for w in StrSplit(RegExReplace(metin, "[^\p{L}\p{N}]+", " "), " ") {
        if StrLen(w) < 2 || durak.Has(w)
            continue
        sonuc.Push(StrLen(w) > 5 ? SubStr(w, 1, 5) : w)
    }
    return sonuc
}

OneriKume(dizi) {
    m := Map()
    for k in dizi
        m[k] := true
    return m
}

OneriDurakKelimeler() {
    m := Map()
    for w in StrSplit("ve ile bir bu şu da de mi mı mu mü için gibi çok daha en ne ki ama fakat ancak veya ya her hiç "
        . "siz sizin size sizi sizler sizlere sizleri ben benim bana beni biz bizim bize bizi olarak olan olur oldu olduğu "
        . "ise kadar şey var yok değil sadece bunu buna bunun bundan şunu tüm lütfen merhaba merhabalar selam bey hanım "
        . "hocam abi abla kardeş nasıl neden niye mı ne bi şu an artık hep zaten yani diye", " ")
        m[w] := true
    return m
}

; kelime dosyası -> [{sol: [[kök, kök], ...], sag: [kök, ...]}]   (dosya değişince yeniden okunur)
OneriKurallari(yol) {
    static onbellek := Map()
    if !FileExist(yol)
        OneriKelimeDosyasiOlustur(yol)
    try yeniDamga := FileGetTime(yol)
    catch
        return []
    if onbellek.Has(yol) && onbellek[yol].damga = yeniDamga
        return onbellek[yol].kurallar
    kurallar := []
    for satir in StrSplit(StrReplace(FileRead(yol, "UTF-8"), "`r"), "`n") {
        satir := Trim(satir)
        if satir = "" || SubStr(satir, 1, 1) = ";" || !InStr(satir, "=")
            continue
        p := StrSplit(satir, "=", , 2)
        sol := [], sag := []
        for parca in StrSplit(p[1], ",")
            if (k := OneriKelimeler(parca)).Length
                sol.Push(k)
        for parca in StrSplit(p[2], ",")
            for k in OneriKelimeler(parca)
                sag.Push(k)
        if sol.Length && sag.Length
            kurallar.Push({sol: sol, sag: sag})
    }
    onbellek[yol] := {damga: yeniDamga, kurallar: kurallar}
    return kurallar
}

; dosya yoksa oluşturur: kayıp dosyası hazır kelimelerle, başka konular boş şablonla
OneriKelimeDosyasiOlustur(yol) {
    if InStr(yol, "kayıp öneri kelimeleri") {
        s := "
    (
; ============================================================
;  KAYIP ÖNERİ KELİMELERİ  -  '🎯 Kayıp yaşayan üyeler için' (Win+X › yeni kayıp)
; ------------------------------------------------------------
;  Her satır:   ÜYENİN yazabileceği kelimeler  =  KISAYOL METİNLERİNDE geçen kelimeler
;  Üye (ya da senin notun) soldakilerden birini içerirse, sağdaki kelimeleri içeren
;  metinler ve cümleler öne çıkar.
;  • Kelimelerin ilk 5 harfi karşılaştırılır: kaybettim / kaybediyorum / kaybetmek aynı sayılır
;  • İki kelimelik ifade (ör. başka site) ancak iki kelime de geçerse sayılır
;  • Büyük / küçük harf fark etmez;  ; ile başlayan satırlar açıklamadır
;  • Kaydettiğin an geçerli olur, programı yeniden başlatmaya gerek yok
;  • Sağ tarafa yazdığın kelimeler 'yeni kayıp' metinlerinde GEÇMELİ, yoksa işe yaramaz
; ============================================================

; ---- Hile / müdahale şüphesi ----
hile, hileli, hilekar, hilekâr, ayar, ayarlı, ayarlıyorsunuz, ayarlamışsınız, müdahale, müdahil, şike, şikeli, bilerek, kasıtlı, kasten, manipüle, sistem, algoritma, yazılım, admin, kontrol ediyorsunuz, elinizde, kısıyorsunuz, düşürüyorsunuz, oynuyorsunuz, oynatmıyor, oynatmıyorsunuz, vermiyor, vermiyorsunuz, kazandırmıyor, kazandırmıyorsunuz, kazandırmaz, sahte, kumpas, tuzak, düzenbaz, dolandırıcı, dolandırıcılık, dolandırıyorsunuz, çalıyorsunuz, soygun, rtp = müdahale, rastgele, sağlayıcı, otomatik, şüphe, değiştiremez, etkisi, sistemi, firmalar, kimse, herhangi

; ---- Kayıp / para gitti ----
kaybettim, kaybediyorum, kaybettiğim, kayıp, kayıptayım, battım, batırdım, batık, eksi, eksideyim, sıfırlandım, sıfır, bitti, bitirdim, gitti, uçtu, eridi, yedi, yuttu, yiyor, götürdü, tüketti, yandım, param, paramı, bakiye, bakiyem, yatırdım, yatırdığım, yatırım, maaşım, hepsi gitti, alamadım, çıkaramadım, çevirmedi, döndürmedi, vurmadı, gelmedi, tutmadı, yapamadım, yapamıyorum, yapamıyon, katlayamadım, kazanamadım, kazanamıyorum = kayıp, kayıpların, kaybı, üzdüğünü, yaşadığınız, durumun

; ---- Sinir / hakaret ----
sinir, sinirliyim, sinirlendim, delirdim, çıldırdım, rezil, rezalet, saçma, berbat, beter, yazıklar, utanmaz, utanmıyor, lanet, kahrolsun, helal etmiyorum, hakkımı helal, beddua, lan, amk, aq, mk, siktir, salak, gerizekalı, şerefsiz, haysiyetsiz, namussuz, hırsız, hırsızlar, yalancı, yalan = sinir, gergin, zorladığını, kırgın, hissetmenizi, anlıyorum

; ---- Bıkkınlık / yorgunluk ----
bıktım, yoruldum, yetti, usandım, tükendim, dayanamıyorum, kafayı yiyeceğim, kafam gitti, uyuyamıyorum, mahvoldum, perişan, bitik, sabrım = yorduğunu, yorgun, yıpratmamanız, zorladığını, mola, ara, sakin

; ---- Üzüntü ----
üzgünüm, üzüldüm, ağlıyorum, ağladım, moralim, morali, kötüyüm, mutsuz, çaresiz, umutsuz, kahroldum, yıkıldım = üzdüğünü, kırgın, hissediyorum, yaşadığınız, görüyorum

; ---- Aynı cevap / robot / geçiştirme ----
aynı şey, aynı cevap, aynı mesaj, tekrar tekrar, ezber, ezberlenmiş, kopyala, kopyala yapıştır, robot, bot musun, makine, hazır mesaj, otomatik mesaj, geçiştirme, geçiştiriyorsun, geçiştiriyorsunuz, oyalıyorsun, oyalama, muhatap, insanla görüşmek, yetkili, üst yetkili, müdür = tekrar, değişmediğini, bozucu, geçiştiriyormuşum, okuyorum, yazdıklarınızı

; ---- Borç / aile / ciddi durum ----
borç, borçlandım, borcum, kredi, kredi kartı, faiz, icra, maaş, kira, evim, arabam, ailem, eşim, karım, kocam, çocuğum, çocuklarım, annem, babam, düğün, harçlık = önemli, huzurunuzdan, kendinize, iyi, olmanız, hiçbir, sağlıklı

; ---- Kaybı geri çıkarma isteği ----
telafi, çıkarmak, çıkaracağım, çıkarmam lazım, geri almak, geri alacağım, kurtarmak, kurtaracağım, son kez, son defa, yatıracağım, tekrar yatıracağım, katlayacağım, zararımı, zararı, acısını = telafi, devam, yıpratıyor, insanı, ayırmanız, sağlıklı, bugün

; ---- Bırakma / şikayet / tehdit ----
hesabımı kapatın, kapatacağım, gidiyorum, bırakıyorum, bıraktım, siliyorum, girmeyeceğim, başka site, rakip, şikayet, şikayet edeceğim, şikayetvar, avukat, savcılık, dava, mahkeme, polis, btk = dürüst, açık, sağlayıcı, rastgele, otomatik, önemli

; ---- Şans / seri / 'ne zaman döner' ----
seri, sıra, sıram, sıra bende, dönecek, döner, ne zaman, önceki, art arda, üst üste, sürekli, her seferinde, bir kere bile, hiç vermedi, hiç kazanmadım, kazandıktan sonra = bağımsızdır, önceki, turu, sonraki, etkilemez, şansa

; ---- Oyun adları ----
slot, casino, kumarhane, rulet, blackjack, bakara, poker, aviator, bonanza, sweet bonanza, olympus, gates of olympus, zeus, starlight, sugar rush, big bass, crash, spin, free spin, freespin, bonus buy, çark, krupiye, canlı casino = oyunlar, sağlayıcı, turu, oyun, sonuçlar

; ---- Teşekkür / vedalaşma ----
teşekkür, teşekkürler, sağol, sağolun, eyvallah, anladım, iyi akşamlar, iyi geceler, iyi günler, görüşürüz, hoşçakal, kib = teşekkür, konuştuğunuz, buradayız, bakın

; ---- 'Sizde / sitenizde' (siteyi suçlama) ----
sizde, sitenizde, siteniz, burada, buradan, sizin site = sitemizdeki, sağlayıcı, oyunlar
    )"
    } else {
        s := "
    (
; ============================================================
;  ÖNERİ KELİMELERİ
;  Her satır:   ÜYENİN yazabileceği kelimeler  =  KISAYOL METİNLERİNDE geçen kelimeler
;  Kelimelerin ilk 5 harfi karşılaştırılır. ; ile başlayan satırlar açıklamadır.
; ============================================================
    )"
    }
    try FileAppend(s, yol, "UTF-8")
}

; ---------- 4) pencere ----------
OneriPenceresi(havuz, sohbet, pencere, tanim) {
    sirali := []
    for a in havuz
        if !a.kullanildi
            sirali.Push(a)
    ; puana göre azalan (eşitse menüdeki sıra) — küçük liste, basit sıralama
    Loop sirali.Length - 1 {
        i := A_Index
        Loop sirali.Length - i {
            j := A_Index
            x := sirali[j], y := sirali[j + 1]
            if (y.puan > x.puan) || (y.puan = x.puan && y.sira < x.sira)
                sirali[j] := y, sirali[j + 1] := x
        }
    }
    tumuKullanildi := !sirali.Length
    for a in havuz
        if a.kullanildi
            sirali.Push(a)
    ; en üstte: senin cümlelerinden birleştirilmiş öneri
    try birlesikler := OneriBirlesik(havuz, sohbet)
    catch as e {
        birlesikler := []
        Log("HATA", "Öneri: birleştirme yapılamadı: " e.Message)
    }
    if !IsObject(birlesikler)
        birlesikler := []
    for i, metin in birlesikler
        sirali.InsertAt(i, {metin: metin, birlesik: i, kullanildi: false, puan: 0})
    enYuksek := 0
    for a in sirali
        enYuksek := Max(enYuksek, a.kullanildi ? 0 : a.puan)

    og := Gui("+AlwaysOnTop -MinimizeBox", "Kayıp yaşayan üyeler için — öneri")
    og.SetFont("s10", "Segoe UI")
    og.SetFont("s11 bold")
    og.Add("Text", "x16 y12 w740", "🎯  " (sohbet.uye != "" ? sohbet.uye : "Üye") "  için en uygun metinler")
    og.SetFont("s9 norm")
    son := RegExReplace(sohbet.uyeMesaj[sohbet.uyeMesaj.Length], "\s+", " ")
    TemaSoluk(og.Add("Text", "x16 y+4 w740 r2", "Son yazdığı: " (StrLen(son) > 220 ? SubStr(son, 1, 220) "…" : son)))
    if sohbet.HasOwnProp("not") && sohbet.not != ""
        TemaSoluk(og.Add("Text", "x16 y+2 w740", "Senin notun: " sohbet.not))
    if tumuKullanildi {
        og.SetFont("s9 bold")
        og.Add("Text", "x16 y+2 w740 cC62828", "⚠  Bu bölümdeki tüm metinler bu sohbette kullanıldı. Yine de göndermek istersen aşağıdan seçebilirsin.")
        og.SetFont("s9 norm")
    }
    og.SetFont("s10")
    lv := og.Add("ListView", "x16 y+8 w740 r10 -Multi NoSort", ["Uygunluk", "Mesaj"])
    for a in sirali {
        if a.HasOwnProp("birlesik")
            durum := "✨ birleşik " a.birlesik
        else if a.kullanildi
            durum := "✔ kullanıldı"
        else if enYuksek <= 0
            durum := "—"
        else
            durum := Round(a.puan / enYuksek * 100) "%"
        lv.Add(, durum, RegExReplace(a.metin, "\s+", " "))
    }
    lv.ModifyCol(1, 95), lv.ModifyCol(2, 620)
    ed := og.Add("Edit", "x16 y+8 w740 r6 ReadOnly")
    og.SetFont("s10 bold")
    bt := og.Add("Button", "x500 y+10 w140 h32 Default", "Yapıştır  (Enter)")
    og.SetFont("s10 norm")
    kp := og.Add("Button", "x+8 w108 h32", "Kapat  (Esc)")
    og.SetFont("s8")
    ke := og.Add("Text", "x16 yp+8 w470 c0F6CBD", "📝 Kelime eşleştirmeleri: " tanim.kelimeDosyasi "  (açmak için tıkla)")
    ke.OnEvent("Click", (*) => Run('notepad.exe "' OneriKelimeYolu(tanim) '"'))

    secili() => (r := lv.GetNext(0)) ? sirali[r] : ""
    goster(*) {
        a := secili()
        ed.Value := IsObject(a) ? StrReplace(a.metin, "`n", "`r`n") : ""
    }
    yapistir(*) {
        a := secili()
        if !IsObject(a)
            return
        og.Destroy()
        kul := OneriKullanilanlar()
        if !kul.Has(sohbet.kimlik)
            kul[sohbet.kimlik] := Map()
        kul[sohbet.kimlik][a.metin] := true
        TuslariBekle()
        YapistirMetin(a.metin, pencere)
    }
    lv.OnEvent("ItemSelect", goster)
    lv.OnEvent("DoubleClick", yapistir)
    bt.OnEvent("Click", yapistir)
    kp.OnEvent("Click", (*) => og.Destroy())
    og.OnEvent("Escape", (*) => og.Destroy())
    og.OnEvent("Close", (*) => og.Destroy())
    TemaUygula(og)
    try PencereSimgesi(og)
    if sirali.Length {
        lv.Modify(1, "Select Focus Vis")
        goster()
    }
    EkrandaGoster(og, "w772")
    lv.Focus()
}
