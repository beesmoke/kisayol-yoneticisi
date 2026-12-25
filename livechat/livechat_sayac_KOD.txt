// ==UserScript==
// @name         LiveChat cevap süresi sayacı (Kısayol)
// @namespace    kisayol-yoneticisi
// @version      5.7
// @description  Her sohbette SON MESAJINDAN beri geçen süreyi (0:01 → 4:00) soldaki sohbet listesinde üyenin adının yanında gösterir. 2:00'da kırmızı olur.
// @match        https://my.livechatinc.com/*
// @match        https://*.livechatinc.com/*
// @match        https://*.livechat.com/*
// @grant        none
// @run-at       document-idle
// @noframes
// ==/UserScript==

(function () {
  'use strict';
  if (window.top !== window) return;        // arka plandaki gizli arşiv sayfasında (çerçeve) çalışma
  // ---------------- AYARLAR ----------------
  // Kısayol programı (Ayarlar › LiveChat cevap sayacı) bu değerleri window.KS_SAYAC_AYAR ile gönderir.
  // Tampermonkey'de kullanılıyorsa aşağıdaki varsayılanlar geçerlidir.
  const VARSAYILAN = { sinir: 240, kirmizi: 120, ton: 'orta', seviye: 40 };   // 4:00 sınır (sabit), 2:00'da kırmızı
  // uyarı sesi tonları: [frekans Hz, süre sn, gecikme ms]  (Kısayol programındaki tabloyla aynı)
  const TONLAR = {
    orta:  [[880, 0.25, 0], [880, 0.25, 350]],
    ince:  [[1320, 0.25, 0], [1320, 0.25, 350]],
    kalin: [[520, 0.3, 0], [520, 0.3, 380]],
    ding:  [[988, 0.35, 0], [784, 0.55, 380]],
    uclu:  [[660, 0.18, 0], [880, 0.18, 200], [1175, 0.3, 400]],
    zil:   [[1046, 0.1, 0], [1046, 0.1, 140], [1046, 0.1, 280], [1046, 0.1, 420]],
    kapali: []
  };
  const ayar = () => Object.assign({}, VARSAYILAN, window.KS_SAYAC_AYAR || {});

  const SURUM = '5.7';
  if (window.__ksSayac) {                  // zaten çalışıyor: sadece yeni süreler geçerli olur
    if (window.__ksSayac !== SURUM)
      console.log('%c[Kısayol] Sayacın ESKİ sürümü çalışıyor. Yeni sürüm için LiveChat sayfasını yenile (F5), sonra ⏱ ile tekrar yükle.', 'color:#c62828;font-weight:bold');
    else
      console.log('%c[Kısayol] Sayaç zaten çalışıyor, süreler güncellendi: ' + JSON.stringify(ayar()), 'color:#2e7d32;font-weight:bold');
    return;
  }
  window.__ksSayac = SURUM;
  const ANAHTAR   = 'ksSayac_v1';
  // ------------------------------------------

  const ZAMAN_RE = /^(now|just now|şimdi|az önce|\d+\s?(s|sec|secs|sn|m|min|mins|dk|h|hr|hrs|sa)\.?)$/i;

  // ---- kayıtlar: { "Üye adı": son mesaj zamanı (ms) } ----
  let kayit = {};
  try { kayit = JSON.parse(localStorage.getItem(ANAHTAR) || '{}'); } catch (e) { kayit = {}; }
  const kaydet = () => { try { localStorage.setItem(ANAHTAR, JSON.stringify(kayit)); } catch (e) {} };
  const uyarildi = {};   // "ad|zaman|esik" -> true  (her uyarı bir kez)

  // ---- stil ----
  const stil = document.createElement('style');
  stil.textContent = `
    .ks-sayac{display:inline-block;margin-left:8px;padding:1px 7px;border-radius:9px;font:600 12px/18px Inter,Segoe UI,Arial,sans-serif;
      color:#fff;vertical-align:middle;cursor:pointer;user-select:none;white-space:nowrap;letter-spacing:.3px}
    .ks-yesil{background:#2e7d32}.ks-kirmizi{background:#c62828}.ks-turuncu{background:#ef6c00}
    .ks-dolu{background:#b71c1c;animation:ksYanip .6s steps(2,start) infinite}
    /* dakika göstergesi (halka): ilerleme dairesi + "1 dk"
       normal: gri halka dakikanın içinde ilerler | 2 dk'ya son 30 sn: turuncu halka boşalır, ortada saniye
       2 dk+: kırmızı | 3 dk'ya son 25 sn: kırmızı halka boşalır, ortada saniye */
    .ks-dk{display:inline-flex;align-items:center;gap:5px;margin-left:6px;height:20px;vertical-align:middle;user-select:none;white-space:nowrap;
      font:700 12px/20px Inter,Segoe UI,Arial,sans-serif;font-variant-numeric:tabular-nums;letter-spacing:.2px;color:#9aa1ad;transition:color .35s}
    .ks-halka{position:relative;width:20px;height:20px;flex:none}
    .ks-halka i{position:absolute;inset:0;border-radius:50%;
      background:conic-gradient(var(--ks-renk,#6b7280) calc(var(--ks-oran,0) * 1%),var(--ks-zemin,#2f3440) 0);
      -webkit-mask:radial-gradient(circle,transparent 6.6px,#000 7.2px);mask:radial-gradient(circle,transparent 6.6px,#000 7.2px)}
    .ks-halka b{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font:800 8.5px/1 Inter,Segoe UI,Arial,sans-serif;color:#fff}
    /* "N dk" yazısı: renkli dolu kapsül (2 dk ve sonrası kırmızı dolu, dikkat çeksin) */
    /* üyenin oy geçmişi: 👍 12  👎 3 */
    .ks-oy{display:inline-flex;align-items:center;gap:6px;margin-left:6px;padding:0 8px;height:18px;line-height:18px;border-radius:9px;
      font:700 12px/18px Inter,Segoe UI,Arial,sans-serif;font-variant-numeric:tabular-nums;vertical-align:middle;white-space:nowrap;user-select:none;
      color:#c7ccd6;background:#2a2f3a;box-shadow:inset 0 0 0 1px rgba(255,255,255,.07)}
    .ks-oy .ks-top{color:#8fb8ff}.ks-oy.ks-oy-bekle .ks-top,.ks-oy .ks-top.ks-bekle{opacity:.55}
    .ks-oy .ks-iyi{color:#34c759}.ks-oy .ks-kotu{color:#ff3b30}.ks-oy.ks-oy-bekle .ks-iyi,.ks-oy.ks-oy-bekle .ks-kotu{opacity:.55}
    .ks-oy span{display:inline-flex;align-items:center;gap:3px}
    .ks-oy svg{width:12px;height:12px;fill:currentColor;flex:none}
    .ks-dk-say{display:inline-block;padding:0 8px;height:18px;line-height:18px;border-radius:9px;font-size:12px;font-weight:800;
      color:#c7ccd6;background:#2a2f3a;box-shadow:inset 0 0 0 1px rgba(255,255,255,.07);transition:background-color .35s,color .35s,box-shadow .35s}
    .ks-dk.ks-dk-yakin .ks-dk-say{color:#fff;background:linear-gradient(90deg,#f59e0b,#ea580c);box-shadow:0 0 6px rgba(234,88,12,.55)}
    .ks-dk.ks-dk-kirmizi .ks-dk-say{color:#fff;background:#ff0800;box-shadow:0 0 0 1px rgba(255,255,255,.18),0 0 8px rgba(255,8,0,.6);
      text-transform:uppercase;letter-spacing:.4px}
    .ks-dk.ks-dk-uc .ks-dk-say{animation:ksKapsulK 1.2s ease-in-out infinite}
    @keyframes ksKapsulK{50%{box-shadow:0 0 0 1px rgba(255,255,255,.3),0 0 14px rgba(255,8,0,.95)}}
    .ks-dk.ks-dk-yakin{color:#f59e0b}
    .ks-dk.ks-dk-yakin .ks-halka{--ks-renk:#f59e0b;--ks-zemin:#3a2a12;animation:ksHalkaT 1.2s ease-in-out infinite}
    .ks-dk.ks-dk-kirmizi{color:#ff3b30}
    .ks-dk.ks-dk-kirmizi .ks-halka{--ks-renk:#ff0800;--ks-zemin:#3a1414}
    .ks-dk.ks-dk-uc .ks-halka{animation:ksHalkaK 1.2s ease-in-out infinite}
    @keyframes ksHalkaT{50%{filter:drop-shadow(0 0 4px rgba(245,158,11,.9))}}
    @keyframes ksHalkaK{50%{filter:drop-shadow(0 0 4px rgba(255,8,0,.95))}}
    @keyframes ksNabiz{50%{box-shadow:0 0 0 1px rgba(245,158,11,.6),0 0 13px rgba(234,88,12,.75)}}
    @keyframes ksYanip{to{visibility:hidden}}`;
  document.head.appendChild(stil);

  // ---- yardımcılar ----
  const metin = el => (el && (el.innerText || el.textContent) || '').trim();

  function yapraklar(kok) {           // içinde başka element olmayan, yazılı elementler
    const sonuc = [];
    const w = document.createTreeWalker(kok, NodeFilter.SHOW_ELEMENT);
    let n;
    while ((n = w.nextNode())) {
      if (n.closest && n.closest('.ks-sayac, .ks-dk, .ks-ses, .ks-oy')) continue;     // bizim rozetler (ve içleri) sayılmaz
      if (n.childElementCount === 0 && metin(n)) sonuc.push(n);
    }
    return sonuc;
  }

  // açık sohbetteki üyenin adı (sohbetin üstündeki başlık)
  function acikSohbet() {
    const h = document.querySelector('[class*="heading-sm"].privacy-masker, [class*="heading"] .privacy-masker');
    return h ? metin(h) : '';
  }

  // soldaki "My chats" sütunu (bulunca hatırlanır, sayfa değişirse yeniden aranır)
  let sutunOnbellek = null, basOnbellek = null;     // liste sütunu + içindeki "My chats" başlığı
  function listeSutunu() {
    if (sutunOnbellek && sutunOnbellek.isConnected && sutunOnbellek.getBoundingClientRect().height > 0) return sutunOnbellek;
    // "My chats (1)" yazısını taşıyan metin düğümü
    const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    let n, bas = null;
    while ((n = w.nextNode())) {
      if (/^\s*(My chats|Sohbetlerim)\b/i.test(n.data) && n.parentElement.getBoundingClientRect().width > 0) { bas = n.parentElement; break; }
    }
    if (!bas) return null;
    // yukarı çık: yüksek ama dar (sohbet listesi sütunu) olan ilk kutu.
    // Ortadaki sohbet akışını (mesaj balonlarını) İÇEREN kutuya asla çıkma: yoksa balonlara da sayaç eklenir
    const akis = gAkisBul();
    const akisGecerli = akis && !akis.contains(bas);
    let el = bas, aday = null;
    while (el.parentElement && el.parentElement !== document.body) {
      el = el.parentElement;
      if (akisGecerli && el.contains(akis)) break;
      const r = el.getBoundingClientRect();
      if (r.width >= 650) break;
      if (r.height > 250) aday = el;
    }
    sutunOnbellek = aday || bas.parentElement;
    basOnbellek = bas;
    return sutunOnbellek;
  }

  // ---- sohbet KİMLİĞİ ----
  // Sayaç üyenin ADINA göre değil, mümkünse LiveChat'in sohbet numarasına (ör. TQ0GBI7B4B) göre tutulur.
  // Böylece: aynı isimli iki üye karışmaz; üye ayrılıp tekrar bağlanınca (yeni sohbet = yeni numara) 0'dan başlar.
  const KIMLIK_RE = /(?:^|[\/_\-:=#])([A-Z0-9]{10})(?=$|[\/_\-?&#])/;
  const kimlikMi = v => { const m = KIMLIK_RE.exec(v || ''); return m && /\d/.test(m[1]) && /[A-Z]/.test(m[1]) ? m[1] : ''; };
  function satirKimligi(satir, sutun) {
    const bak = el => {
      for (const a of ['href', 'data-id', 'data-chat-id', 'data-chatid', 'data-testid', 'id', 'data-key', 'data-thread-id']) {
        const k = kimlikMi(el.getAttribute && el.getAttribute(a));
        if (k) return k;
      }
      return '';
    };
    let el = satir;
    for (let i = 0; i < 4 && el && el !== sutun; i++, el = el.parentElement) { const k = bak(el); if (k) return k; }
    for (const a of satir.querySelectorAll('a[href], [data-id], [data-chat-id], [data-testid], [id]')) { const k = bak(a); if (k) return k; }
    return '';
  }
  const acikKimlik = () => kimlikMi(location.pathname + location.hash);
  // satır seçili mi (açık olan sohbet)
  const satirSecili = satir => !!(satir.matches('[aria-selected="true"], [aria-current]:not([aria-current="false"]), [class*="selected"], [class*="active"]')
    || satir.querySelector('[aria-selected="true"], [aria-current]:not([aria-current="false"])'));

  // listedeki sohbet satırları -> [{ad, adEl, satir, anahtar}]
  function satirlar() {
    const sutun = listeSutunu();
    if (!sutun) return [];
    const akis = sohbetAkisi();
    const akisGecerli = akis && !akis.contains(sutun) ? akis : null;   // akış = liste değilse
    const sonuc = [], gorulen = new Set();
    for (const z of yapraklar(sutun)) {
      if (!ZAMAN_RE.test(metin(z))) continue;
      if (akisGecerli && akisGecerli.contains(z)) continue;          // mesaj balonundaki "now" / saat: sohbet satırı değil
      // zamandan yukarı çıkıp satırı bul (avatar + ad + son mesaj + zaman)
      let satir = z.parentElement;
      while (satir && satir !== sutun) {
        const r = satir.getBoundingClientRect();
        if (r.height >= 40 && yapraklar(satir).length >= 3) break;
        if (r.height > 140) { satir = null; break; }
        satir = satir.parentElement;
      }
      if (!satir || satir === sutun || gorulen.has(satir)) continue;
      // gerçek sohbet satırı "My chats" başlığıyla aynı sütunda, aynı hizada başlar;
      // ortadaki mesaj balonları (sağda / ortada) burada elenir
      if (basOnbellek && basOnbellek.isConnected) {
        const br = basOnbellek.getBoundingClientRect(), sr = satir.getBoundingClientRect();
        if (Math.abs(sr.left - br.left) > 140 || sr.width > 700) continue;
      }
      gorulen.add(satir);
      // ad: önce LiveChat'in isim alanı (privacy-masker), yoksa ilk anlamlı yazı (etiket / rozet / sayı değil)
      const uygun = y => { const t = metin(y); return t.length >= 2 && !ZAMAN_RE.test(t) && !/^\d+$/.test(t); };
      const adEl = yapraklar(satir).find(y => uygun(y) && y.closest('.privacy-masker')) || yapraklar(satir).find(uygun);
      if (adEl) sonuc.push({ ad: metin(adEl), adEl, satir, kimlik: satirKimligi(satir, sutun) });
    }
    // anahtar: sohbet numarası varsa o; yoksa ad (aynı addan ikinci satır "ad#2" olur, karışmasın)
    const kac = {};
    for (const r of sonuc) {
      if (r.kimlik) { r.anahtar = 'id:' + r.kimlik; continue; }
      kac[r.ad] = (kac[r.ad] || 0) + 1;
      r.anahtar = kac[r.ad] === 1 ? r.ad : r.ad + '#' + kac[r.ad];
    }
    return sonuc;
  }

  // olay günlüğü (teşhis için, konsolda ksSayacTeshis().olaylar)
  const olaylar = [];
  const olay = (...x) => { olaylar.push(new Date().toLocaleTimeString() + ' ' + x.join(' ')); if (olaylar.length > 60) olaylar.shift(); };

  // ---- ses ----
  let ses = null;
  function nota(frekans, sure, kazanc) {
    try {
      ses = ses || new (window.AudioContext || window.webkitAudioContext)();
      const o = ses.createOscillator(), g = ses.createGain();
      o.frequency.value = frekans; o.connect(g); g.connect(ses.destination);
      g.gain.setValueAtTime(kazanc, ses.currentTime);
      g.gain.exponentialRampToValueAtTime(0.001, ses.currentTime + sure);
      o.start(); o.stop(ses.currentTime + sure);
    } catch (e) {}
  }
  function uyariCal(tekrar) {
    const a = ayar(), notalar = TONLAR[a.ton] || TONLAR.orta;
    const kazanc = 0.4 * Math.max(5, Math.min(100, a.seviye)) / 100;
    for (let k = 0; k < tekrar; k++)
      for (const [f, d, g] of notalar) setTimeout(() => nota(f, d, kazanc), g + k * 900);
  }

  // ---- mesaj gönderildi: açık sohbetin sayacı 0:01'den yeniden başlar ----
  // açık olan sohbetin listedeki satır anahtarı
  function acikSatirAnahtari(liste) {
    const id = acikKimlik();
    if (id && liste.some(r => r.kimlik === id)) return 'id:' + id;
    const ad = acikSohbet();
    const ayni = liste.filter(r => r.ad === ad);
    const r = ayni.length > 1 ? (ayni.find(x => satirSecili(x.satir)) || ayni[0]) : ayni[0];
    return r ? r.anahtar : ad;
  }
  function isaretle() {
    const anahtar = acikSatirAnahtari(satirlar());
    if (!anahtar) return;
    kayit[anahtar] = Date.now();
    olay('mesaj', anahtar);
    kaydet();
    guncelle();
  }

  // Enter ile gönderme (Kısayol programının yapıştırıp Enter'a basması da buraya düşer)
  document.addEventListener('keydown', e => {
    if (e.key !== 'Enter' || e.shiftKey || e.isComposing) return;
    const t = e.target;
    if (!(t && (t.isContentEditable || t.tagName === 'TEXTAREA'))) return;
    if (!(t.value || t.innerText || '').trim()) return;
    isaretle();
  }, true);

  // "Send" düğmesiyle gönderme
  document.addEventListener('click', e => {
    const b = e.target.closest && e.target.closest('button');
    if (b && /^(send|gönder)$/i.test(metin(b))) isaretle();
  }, true);

  // sohbet kapandı mı? Satırda "Archived - customer left the chat" / "Chat closed" gibi yazı varsa
  const KAPALI_RE = /\barchived\b|customer left the chat|left the chat|chat (has been |was )?(closed|ended|archived)|sohbet(i)? (sonland|kapand|arşivlen)|sohbetten ayrıldı/i;
  const satirKapali = satir => yapraklar(satir).some(y => KAPALI_RE.test(metin(y)));

  // ---- her saniye: rozetleri güncelle ----
  // Yeni sohbet (üye ilk kez bağlandı ya da ayrılıp TEKRAR bağlandı) -> sayaç 0:00 / 0 dk'dan başlar.
  //   - listede yeni beliren isim  = yeni sohbet
  //   - kapanmış (Archived / left the chat) görülen bir isim yeniden açık satırda görünürse = tekrar bağlandı
  // Sayfa ilk açıldığında listede zaten olan sohbetler "yeni" sayılmaz (kayıtlı süreleri korunur).
  let oncekiAdlar = new Set(), oncekiAdi = {};
  let listeGoruldu = false;                    // sohbet listesi bu sayfada en az bir kez görüldü mü
  const kapananlar = new Set();                // sohbeti kapanmış görülen üyeler
  function guncelle() {
    const simdi = Date.now();
    // önceki sürümden mesaj balonlarına yanlışlıkla eklenmiş rozetleri temizle
    const akisT = sohbetAkisi();
    if (akisT && !akisT.contains(listeSutunu() || document.body))
      for (const r of akisT.querySelectorAll('.ks-sayac, .ks-dk, .ks-oy')) r.remove();
    const { sinir: SINIR_SN, kirmizi: KIRMIZI_SN } = ayar();
    const sinirYazi = Math.floor(SINIR_SN / 60) + ':' + String(SINIR_SN % 60).padStart(2, '0');
    const liste = satirlar();
    // her satırın açık / kapalı durumu; aynı isimden hem kapanmış hem yeni açık satır olabilir
    for (const r of liste) r.kapali = satirKapali(r.satir);
    const adi = {};                                                     // anahtar -> üye adı
    for (const r of liste) adi[r.anahtar] = r.ad;
    const acikAdlar = new Set(liste.filter(r => !r.kapali).map(r => r.anahtar));
    const kapaliAdlar = new Set(liste.filter(r => r.kapali && !acikAdlar.has(r.anahtar)).map(r => r.anahtar));
    const simdikiAdlar = new Set(liste.map(x => x.anahtar));
    let degisti = false;
    // eski sürümden kalan, ada göre tutulmuş kayıt -> sohbet numarasına taşı
    for (const r of liste) if (r.kimlik && !kayit[r.anahtar] && kayit[r.ad] && !listeGoruldu) { kayit[r.anahtar] = kayit[r.ad]; delete kayit[r.ad]; degisti = true; }
    // kapanan sohbet: sayma, kaydı sil, "kapandı" diye hatırla
    for (const ad of kapaliAdlar) {
      if (!kapananlar.has(ad)) olay('kapandı', ad);
      kapananlar.add(ad);
      if (kayit[ad]) { delete kayit[ad]; degisti = true; }
      oyYenilensin(ad);
      gecmisBitir(adi[ad]);                                             // sohbet bitti: metnini dosyaya yaz
    }
    for (const ad of acikAdlar) {
      const yeniBelirdi = listeGoruldu && !oncekiAdlar.has(ad);     // listede yeni beliren sohbet
      const tekrarBaglandi = kapananlar.has(ad);                       // kapanmıştı, yine açık satırda
      if (yeniBelirdi || tekrarBaglandi) {
        gecmisBitir(adi[ad]);                                           // aynı isimli eski sohbet kaldıysa önce onu kaydet
        kapananlar.delete(ad);
        olay(tekrarBaglandi ? 'tekrar bağlandı' : 'yeni sohbet', ad, kayit[ad] ? '(eski kayıt ' + Math.round((simdi - kayit[ad]) / 1000) + ' sn silindi)' : '');
        kayit[ad] = simdi;                                              // yeni sohbet: 0:00 / 0 dk'dan başla
        for (const k in uyarildi) if (k.startsWith(ad + '|')) delete uyarildi[k];
        degisti = true;
      } else if (!listeGoruldu && kayit[ad] && simdi - kayit[ad] > SINIR_SN * 1000) {
        delete kayit[ad]; degisti = true;                               // sayfa açılışında çoktan dolmuş eski kayıt
      }
    }
    if (degisti) kaydet();
    // liste görünüyorsa (boş da olsa) hatırla; liste hiç yoksa (başka sayfaya geçildi) eskisini koru
    const sutunVar = (() => { const c = listeSutunu(); return !!c && c.getBoundingClientRect().height > 0; })();
    if (sutunVar && listeGoruldu)                                       // listeden tamamen kaybolan sohbet = bitti
      for (const ad of oncekiAdlar) if (!simdikiAdlar.has(ad)) {
        oyYenilensin(ad);
        gecmisBitir(oncekiAdi[ad] || ad);
        olay('listeden kalktı', ad);
      }
    if (sutunVar || simdikiAdlar.size > 0) { oncekiAdlar = simdikiAdlar; oncekiAdi = adi; listeGoruldu = true; }
    for (const { anahtar: ad, adEl, satir, kapali } of liste) {
      let rozet = satir.querySelector('.ks-sayac');
      const zaman = kayit[ad];
      let dkRozet = satir.querySelector('.ks-dk');
      const sesBtn = satir.querySelector('.ks-ses');            // eski sürümden kalan zil düğmesi varsa kaldır
      if (sesBtn) sesBtn.remove();
      // kapanmış satırda (arşivlendi / üye ayrıldı) ya da kayıt yoksa rozet gösterilmez
      if (kapali || !zaman) { if (rozet) rozet.remove(); if (dkRozet) dkRozet.remove(); const oe = satir.querySelector('.ks-oy'); if (oe) oe.remove(); continue; }
      if (!rozet) {
        rozet = document.createElement('span');
        rozet.className = 'ks-sayac';
        rozet.title = 'Son mesajından beri geçen süre. Sağ tık: sayacı kaldır.';
        rozet.addEventListener('contextmenu', ev => { ev.stopPropagation(); ev.preventDefault(); delete kayit[rozet.dataset.ad]; kaydet(); rozet.remove(); for (const d of satir.querySelectorAll('.ks-dk, .ks-ses')) d.remove(); }, true);
        adEl.insertAdjacentElement('afterend', rozet);
      }
      // dakika göstergesi: saatin DAKİKASINA göre sayar (LiveChat'teki mesaj saati gibi, saniye önemsiz)
      //   01:50'de yazdıysan saat 01:51 olunca "1 dk", 01:52'de "2 dk" ... (tam 60 sn dolmasını beklemez)
      if (!dkRozet || dkRozet.previousElementSibling !== rozet || !dkRozet.querySelector('.ks-halka')) {   // eski sürümün rozeti de yenilenir
        if (dkRozet) dkRozet.remove();
        dkRozet = document.createElement('span');
        dkRozet.className = 'ks-dk';
        dkRozet.innerHTML = '<span class="ks-halka"><i></i><b></b></span><span class="ks-dk-say"></span>';
        dkRozet.title = 'Saatin dakikasına göre: son mesajını attığın dakikadan bu yana kaç dakika geçti';
        rozet.insertAdjacentElement('afterend', dkRozet);
      }
      const dk = Math.floor(simdi / 60000) - Math.floor(zaman / 60000);
      // 2 dk olmasına 30 sn ve daha az kaldıysa parantez içinde geri sayım:  "1 dk (25 sn)"  (turuncu)
      // bir sonraki dakikaya kalan saniye: 2 dk'ya son 30 sn (turuncu), 3 dk'ya son 25 sn (kırmızı) geri sayılır
      const ikiyeKalan = Math.ceil(((Math.floor(simdi / 60000) + 1) * 60000 - simdi) / 1000);
      const yakin = dk === 1 && ikiyeKalan <= 30;
      const ucYakin = dk === 2 && ikiyeKalan <= 25;
      const pencere = yakin ? 30 : 25;
      const sayEl = dkRozet.querySelector('.ks-dk-say'), halka = dkRozet.querySelector('.ks-halka'), snEl = halka.querySelector('b');
      if (sayEl.textContent !== dk + ' dk') sayEl.textContent = dk + ' dk';
      const geriYazi = (yakin || ucYakin) ? String(ikiyeKalan) : '';
      if (snEl.textContent !== geriYazi) snEl.textContent = geriYazi;
      // halkanın doluluğu: geri sayımda kalan süre (boşalır), değilse dakikanın içinde geçen süre (dolar); 3 dk+ tam dolu
      const oran = (yakin || ucYakin) ? ikiyeKalan / pencere * 100 : dk >= 3 ? 100 : (60 - ikiyeKalan) / 60 * 100;
      halka.style.setProperty('--ks-oran', Math.max(0, Math.min(100, oran)).toFixed(1));
      dkRozet.title = (yakin || ucYakin) ? (dk + 1) + ' dakikaya ' + ikiyeKalan + ' saniye kaldı' : 'Saatin dakikasına göre: son mesajını attığın dakikadan bu yana kaç dakika geçti';
      dkRozet.classList.toggle('ks-dk-uc', ucYakin);
      dkRozet.classList.toggle('ks-dk-yakin', yakin);
      dkRozet.classList.toggle('ks-dk-kirmizi', dk >= 2);          // 2 dk olunca şeker kırmızısı
      rozet.dataset.ad = ad;
      oyRozeti(ad, satir, dkRozet);
      const gecen = Math.max(1, Math.floor((simdi - zaman) / 1000));   // 0:01'den başlar
      let sinif, yazi;
      if (gecen >= SINIR_SN) {
        sinif = 'ks-dolu'; yazi = sinirYazi + ' ⚠';
      } else {
        yazi = Math.floor(gecen / 60) + ':' + String(gecen % 60).padStart(2, '0');
        // yeşil -> (ayarlanan süre) turuncu -> (1 dk sonra) kırmızı -> (4:00) ⚠
        sinif = gecen < KIRMIZI_SN ? 'ks-yesil' : gecen < KIRMIZI_SN + 60 ? 'ks-turuncu' : 'ks-kirmizi';
      }
      rozet.className = 'ks-sayac ' + sinif;
      rozet.textContent = yazi;
      // uyarı sesleri (Ayarlar'da seçilen ses): turuncu olunca 1 kez, kırmızı olunca 1 kez,
      // süre dolunca (⚠) 2 kez çalar — her biri bir kez
      for (const [esik, tekrar] of [[KIRMIZI_SN, 1], [KIRMIZI_SN + 60, 1], [SINIR_SN, 2]]) {
        if (esik !== SINIR_SN && esik >= SINIR_SN) continue;
        const k = ad + '|' + zaman + '|' + esik;
        if (gecen >= esik && gecen < esik + 3 && !uyarildi[k]) { uyarildi[k] = true; uyariCal(tekrar); }
      }
    }
    // 30 dakikadan eski kayıtları temizle (kapanmış sohbetler)
    for (const ad in kayit) if (simdi - kayit[ad] > 30 * 60 * 1000) delete kayit[ad];
  }

  // ==================== ÜYE OYLARI (👍 / 👎) ====================
  // Sohbeti açınca formdaki "Kullanıcı Adınız" okunur; arka planda GİZLİ bir arşiv sayfası
  //   /archives?query=KULLANICIADI&rate=rated_good   ve   …&rate=rated_bad
  // açılıp "N chats" sayıları alınır, sayacın yanında  👍 N  👎 N  gösterilir. Ekranın değişmez.
  // Sonuç 3 saat hatırlanır (localStorage); sohbet bitince o üyenin sonucu yenilenir.
  const OY_ANAHTAR = 'ksOy_v3', OY_SURE = 3 * 3600 * 1000, OY_HATA_SURE = 10 * 60 * 1000;
  let oylar = {};
  try { oylar = JSON.parse(localStorage.getItem(OY_ANAHTAR) || '{}'); } catch (e) { oylar = {}; }
  for (const k in oylar) if (oylar[k].yukleniyor || Date.now() - (oylar[k].zaman || 0) > OY_SURE) delete oylar[k];
  const oyKaydet = () => {
    const kalici = {};
    for (const k in oylar) if (!oylar[k].yukleniyor) { kalici[k] = Object.assign({}, oylar[k]); delete kalici[k].topBekle; }
    try { localStorage.setItem(OY_ANAHTAR, JSON.stringify(kalici)); } catch (e) {}
  };
  const kullaniciAdlari = {};               // satır anahtarı -> kullanıcı adı
  let adAdayi = null;                       // { anahtar, ad, sayi }: iki okumada aynı çıkınca kabul edilir
  const oyKuyruk = [];
  let oyCalisiyor = false;

  // açık sohbetteki "Kullanıcı Adınız" (sohbetteki Pre-chat form ya da sağdaki Details)
  function acikKullaniciAdi() {
    const yap = gYapraklar(document.body, 9000);
    for (let i = 0; i < yap.length - 1; i++) {
      if (!/^(kullanıcı ad[ıi]n[ıi]z|kullanıcı adı|username|user name)\s*:?$/i.test(gMetin(yap[i]))) continue;
      if (!yap[i].getBoundingClientRect().width) continue;
      for (let j = i + 1; j < Math.min(i + 4, yap.length); j++) {
        const t = gMetin(yap[j]).trim();
        if (!t || /^[:\-–•]+$/.test(t)) continue;
        return t.length <= 60 && !/\s{2,}/.test(t) ? t : '';
      }
    }
    return '';
  }

  // açık sohbetin kullanıcı adını öğren (sohbet değişirken eski sohbetin adı karışmasın: iki kez aynı okunmalı)
  function oyAdOgren(liste) {
    const anahtar = acikSatirAnahtari(liste);
    if (!anahtar || kullaniciAdlari[anahtar] || !liste.some(r => r.anahtar === anahtar && !r.kapali)) { adAdayi = null; return; }
    const ad = acikKullaniciAdi();
    if (!ad) { adAdayi = null; return; }
    // ortadaki başlık bu satırın üyesini gösteriyorsa sohbet ekranı yüklenmiştir: hemen kabul et
    const satir = liste.find(r => r.anahtar === anahtar);
    const baslikUyuyor = satir && gSohbetAdlari(sohbetAkisi()).uye === satir.ad;
    if (baslikUyuyor || (adAdayi && adAdayi.anahtar === anahtar && adAdayi.ad === ad)) {
      kullaniciAdlari[anahtar] = ad;
      adAdayi = null;
      olay('kullanıcı adı', anahtar, ad);
      oyIste(ad, true);
    } else adAdayi = { anahtar, ad };
  }

  // arşiv sayfasındaki sonuç sayısı: "2 chats" -> 2, "sonuç yok" -> 0, bulunamazsa null
  function arsivSayisiOku(d) {
    let m;
    // "2 chats" yazısı sayfada iki ayrı parça olabilir ("2" + " chats"): kutunun TAMAMININ yazısına bakılır
    for (const el of d.querySelectorAll('div, span, p, small, label, h1, h2, h3, h4, h5, h6')) {
      if (el.childElementCount > 4) continue;
      const t = (el.textContent || '').replace(/\s+/g, ' ').trim();
      if (t.length > 20) continue;
      if ((m = /^(\d[\d.,]*) ?chats?$/i.exec(t))) return parseInt(m[1].replace(/[.,]/g, ''), 10);
    }
    const tum = (d.body.innerText || '').slice(0, 4000);
    if (/\bno (chats|results|archives|conversations)\b|nothing (was )?found|no matching|couldn.?t find|0 results|bulunamad/i.test(tum)) return 0;
    return null;
  }

  // ---- HIZLI YOL: arka planda hep açık duran iki arşiv sayfası (biri rated_good, biri rated_bad) ----
  // Üye gelince sayfa baştan yüklenmez; sadece arama kutusuna kullanıcı adı yazılır -> 1-3 sn.
  // Bu gizli sayfaların sesleri ve masaüstü bildirimleri kapatılır (aynı bildirim iki kez çalmasın).
  const arsivCerceveleri = {};
  function cerceveSustur(f) {
    try {
      const w = f.contentWindow;
      if (!w || w.__ksSessiz) return;
      w.__ksSessiz = true;
      w.HTMLMediaElement.prototype.play = function () { try { this.muted = true; } catch (e) {} return Promise.resolve(); };
      const AC = w.AudioContext || w.webkitAudioContext;
      if (AC) {
        const Sessiz = function (...a) { const c = new AC(...a); try { c.suspend(); } catch (e) {} c.resume = () => Promise.resolve(); return c; };
        Sessiz.prototype = AC.prototype;
        w.AudioContext = Sessiz; w.webkitAudioContext = Sessiz;
      }
      const N = function () { return { close() {}, addEventListener() {}, removeEventListener() {} }; };
      N.permission = 'denied'; N.requestPermission = () => Promise.resolve('denied');
      w.Notification = N;
      // gizli sayfa kendi arama kutusuna odaklanmaya çalışırsa engelle
      w.HTMLElement.prototype.focus = function () {};
    } catch (e) {}
  }
  function arsivCercevesi(oran) {
    let f = arsivCerceveleri[oran];
    if (f && f.isConnected) return f;
    f = document.createElement('iframe');
    f.setAttribute('aria-hidden', 'true');
    f.tabIndex = -1;
    f.inert = true;                         // gizli sayfa klavye odağını ALAMAZ (yazdıkların / kısayollar ona gitmesin)
    f.style.cssText = 'position:fixed;left:-12000px;top:0;width:1280px;height:900px;opacity:0;pointer-events:none;border:0';
    f.addEventListener('load', () => { cerceveSustur(f); setTimeout(() => cerceveSustur(f), 1500); });
    f.src = location.origin + '/archives' + (oran ? '?rate=' + oran : '');     // oran '' = bütün sohbetler (toplam)
    document.body.appendChild(f);
    arsivCerceveleri[oran] = f;
    return f;
  }
  function aramaKutusu(d) {
    const kutular = [...d.querySelectorAll('input')].filter(x => x.getBoundingClientRect().width > 0 && !/^(checkbox|radio|hidden)$/i.test(x.type));
    return kutular.find(x => /search|ara/i.test((x.placeholder || '') + ' ' + (x.getAttribute('aria-label') || '') + ' ' + x.type)) || null;
  }
  function oySayisiHizli(ad, oran) {
    return new Promise(coz => {
      const f = arsivCercevesi(oran);
      const bas = Date.now();
      let yazildi = 0, son = null, ayni = 0, bitti = false;
      const bitir = v => { if (bitti) return; bitti = true; clearInterval(zam); coz(v); };
      const zam = setInterval(() => {
        if (Date.now() - bas > 25000) return bitir(null);                    // olmadı: yavaş yola geç
        let d, w;
        try { d = f.contentDocument; w = f.contentWindow; } catch (e) { return bitir(null); }
        if (!d || !d.body) return;
        cerceveSustur(f);
        const kutu = aramaKutusu(d);
        if (!kutu) return;                                                     // sayfa henüz yükleniyor
        if (!yazildi) {
          // React'in fark etmesi için değer "yerel" ayarlayıcıyla yazılır + input olayı
          const ayar = Object.getOwnPropertyDescriptor(w.HTMLInputElement.prototype, 'value').set;
          ayar.call(kutu, ad);
          kutu.dispatchEvent(new w.Event('input', { bubbles: true }));
          kutu.dispatchEvent(new w.Event('change', { bubbles: true }));
          kutu.dispatchEvent(new w.KeyboardEvent('keydown', { key: 'Enter', code: 'Enter', keyCode: 13, bubbles: true }));
          yazildi = Date.now();
          return;
        }
        if (kutu.value.trim().toLowerCase() !== ad.toLowerCase()) { yazildi = 0; return; }   // kutu sıfırlandı: yeniden yaz
        if (Date.now() - yazildi < 800) return;                                // sonuçlar yenilensin
        let adresUyuyor = false;
        try { adresUyuyor = decodeURIComponent(w.location.search.replace(/\+/g, ' ')).toLowerCase().includes(ad.toLowerCase()); } catch (e) {}
        const deger = arsivSayisiOku(d);
        if (deger === null || deger > 400) { son = null; ayni = 0; if (Date.now() - yazildi > 15000) bitir(-1); return; }
        if (deger === son) ayni++; else { son = deger; ayni = 0; }
        if (ayni >= (adresUyuyor ? 2 : 4)) bitir(deger);                      // adres de aramayı gösteriyorsa daha çabuk
      }, 300);
    });
  }

  // YAVAŞ YOL (yedek): arşiv sayfası arama adresiyle baştan yüklenir
  // gizli arşiv sayfasından bir sayı: "2 chats" -> 2  (olmazsa null)
  function oySayisiAl(ad, oran) {
    return new Promise(coz => {
      const f = document.createElement('iframe');
      f.setAttribute('aria-hidden', 'true');
      f.tabIndex = -1;
      f.inert = true;
      f.style.cssText = 'position:fixed;left:-12000px;top:0;width:1280px;height:900px;opacity:0;pointer-events:none;border:0';
      f.src = location.origin + '/archives?query=' + encodeURIComponent(ad) + (oran ? '&rate=' + oran : '');
      const bas = Date.now();
      let bitti = false, son = null, ayni = 0, aramaZamani = 0, sonOkunan = null;
      const bitir = v => {
        if (bitti) return;
        bitti = true;
        clearInterval(zam);
        try { f.src = 'about:blank'; } catch (e) {}
        setTimeout(() => f.remove(), 800);
        coz(v);
      };
      const zam = setInterval(() => {
        if (Date.now() - bas > 40000) return bitir(null);
        let d;
        try { d = f.contentDocument; } catch (e) { return bitir(null); }      // sayfa çerçevede açılmıyor
        if (!d || !d.body) return;
        const giris = [...d.querySelectorAll('input')].find(x => x.value && x.value.trim().toLowerCase() === ad.toLowerCase());
        if (!giris) { son = null; ayni = 0; aramaZamani = 0; return; }        // arama henüz uygulanmadı
        if (!aramaZamani) aramaZamani = Date.now();
        const deger = arsivSayisiOku(d);
        sonOkunan = deger;
        // hiç sohbeti olmayan üye: arama uygulandı ama 15 sn boyunca hiçbir sayı yazısı çıkmadı -> -1 (tahmini 0)
        if (deger === null && Date.now() - aramaZamani > 15000) return bitir(-1);
        if (deger === null || deger > 400) { son = null; ayni = 0; return; }   // 400+: aramasız toplam sayı (henüz yüklenmedi)
        if (deger === son) ayni++; else { son = deger; ayni = 0; }
        if (ayni >= 5 && Date.now() - bas > 5000) bitir(deger);                // 2,5 sn boyunca aynı kaldı
      }, 500);
      document.body.appendChild(f);
    });
  }

  async function oyIsle() {
    if (oyCalisiyor || !oyKuyruk.length) return;
    oyCalisiyor = true;
    const ad = oyKuyruk.shift();
    try {
      // 👍 beğeni, 👎 kötü oy ve 💬 toplam sohbet: üçü AYNI ANDA aranır; oylar hazır olunca hemen
      // gösterilir, toplam sayı gelince ayrıca eklenir (birbirini beklemez)
      const topSoz = (async () => {
        let top = await oySayisiHizli(ad, '');
        if (top === null || top < 0) {
          const t2 = await oySayisiAl(ad, '');
          if (t2 !== null && (top === null || t2 >= 0)) top = t2;
        }
        return top;
      })();
      let [iyi, kotu] = await Promise.all([oySayisiHizli(ad, 'rated_good'), oySayisiHizli(ad, 'rated_bad')]);
      if (iyi === null || kotu === null || iyi < 0 || kotu < 0) {             // hızlı yol olmadıysa sayfayı adresle yükle
        olay('oy', ad, 'hızlı yol sonuç vermedi, sayfa yeniden yükleniyor');
        [iyi, kotu] = await Promise.all([oySayisiAl(ad, 'rated_good'), oySayisiAl(ad, 'rated_bad')]);
      }
      const eskiTop = oylar[ad] ? oylar[ad].top : undefined;
      if (iyi === null || kotu === null) oylar[ad] = { hata: true, zaman: Date.now() };
      else {
        // -1 = sayı yazısı hiç bulunamadı: büyük ihtimalle hiç sohbeti yok (0), ama kesin değil -> kısa süre hatırlanır
        oylar[ad] = { iyi: Math.max(0, iyi), kotu: Math.max(0, kotu), top: eskiTop, topBekle: true,
                      zaman: Date.now(), tahmini: iyi < 0 || kotu < 0 };
        oyKaydet();
      }
      const top = await topSoz;
      const o = oylar[ad];
      if (o && !o.hata) {
        delete o.topBekle;
        if (top !== null) o.top = Math.max(0, top, o.iyi + o.kotu);
        if (top === null || top < 0) o.tahmini = true;
      }
    } catch (e) {
      oylar[ad] = { hata: true, zaman: Date.now() };
    }
    olay('oy', ad, JSON.stringify(oylar[ad]));
    if (oylar[ad].hata) console.log('%c[Kısayol] Oy geçmişi alınamadı: ' + ad + ' (arşiv sayfası arka planda açılamadı)', 'color:#c62828');
    oyKaydet();
    oyCalisiyor = false;
    setTimeout(oyIsle, 300);
  }

  // yeniSohbet: üyenin YENİ bir sohbeti açıldı -> başka temsilcilerle yaptığı son sohbetlerin oyları da
  // eklenmiş olabilir; 1 dakikadan eski sonuç yeniden okunur (beklerken eski sayılar soluk görünür)
  function oyIste(ad, yeniSohbet) {
    const k = oylar[ad];
    if (k && k.yukleniyor) return;
    const yas = k ? Date.now() - (k.zaman || 0) : Infinity;
    if (k && yas < (yeniSohbet && !k.hata ? 60 * 1000 : (k.hata || k.tahmini ? OY_HATA_SURE : OY_SURE))) return;
    oylar[ad] = { yukleniyor: true, zaman: Date.now(), iyi: k && !k.hata ? k.iyi : undefined, kotu: k && !k.hata ? k.kotu : undefined,
                  top: k && !k.hata ? k.top : undefined };
    if (!oyKuyruk.includes(ad)) oyKuyruk.push(ad);
    oyIsle();
  }

  // sohbet bitti: bu üyenin sonucu bir dahaki sefere yeniden alınsın (yeni oy eklenmiş olabilir)
  function oyYenilensin(anahtar) {
    const ad = kullaniciAdlari[anahtar];
    if (ad && oylar[ad] && !oylar[ad].yukleniyor) { delete oylar[ad]; oyKaydet(); }
    delete kullaniciAdlari[anahtar];
  }

  // satırdaki  👍 N  👎 N  rozeti
  function oyRozeti(anahtar, satir, sonra) {
    const ad = kullaniciAdlari[anahtar], o = ad && oylar[ad];
    let el = satir.querySelector('.ks-oy');
    if (!o || o.hata) { if (el) el.remove(); return; }
    if (!el) {
      el = document.createElement('span');
      el.className = 'ks-oy';
    }
    if (el.previousElementSibling !== sonra) sonra.insertAdjacentElement('afterend', el);
    // başparmak simgeleri yazı renginde çizilir: beğeni yeşil, kötü oy kırmızı
    const YUKARI = '<svg viewBox="0 0 24 24"><path d="M1 21h4V9H1v12zm22-11c0-1.1-.9-2-2-2h-6.31l.95-4.57.03-.32c0-.41-.17-.79-.44-1.06L14.17 1 7.59 7.59C7.22 7.95 7 8.45 7 9v10c0 1.1.9 2 2 2h9c.83 0 1.54-.5 1.84-1.22l3.02-7.05c.09-.23.14-.47.14-.73v-2z"/></svg>';
    const ASAGI = '<svg viewBox="0 0 24 24"><path d="M15 3H6c-.83 0-1.54.5-1.84 1.22l-3.02 7.05c-.09.23-.14.47-.14.73v2c0 1.1.9 2 2 2h6.31l-.95 4.57-.03.32c0 .41.17.79.44 1.06L9.83 23l6.59-6.59c.36-.36.58-.86.58-1.41V5c0-1.1-.9-2-2-2zm4 0v12h4V3h-4z"/></svg>';
    const goster = v => (o.yukleniyor && v === undefined) ? '…' : v;     // yenilenirken eski sayı soluk kalır
    const topYukleniyor = o.yukleniyor || o.topBekle;
    const SOHBET = '<svg viewBox="0 0 24 24"><path d="M20 2H4c-1.1 0-2 .9-2 2v18l4-4h14c1.1 0 2-.9 2-2V4c0-1.1-.9-2-2-2z"/></svg>';
    const html = '<span class="ks-iyi">' + YUKARI + goster(o.iyi) + '</span>'
      + '<span class="ks-kotu">' + ASAGI + goster(o.kotu) + '</span>'
      + (o.top !== undefined || topYukleniyor ? '<span class="ks-top' + (topYukleniyor ? ' ks-bekle' : '') + '">' + SOHBET + (topYukleniyor && o.top === undefined ? '…' : o.top) + '</span>' : '');
    if (el.dataset.h !== html) { el.innerHTML = html; el.dataset.h = html; }
    el.classList.toggle('ks-oy-bekle', !!o.yukleniyor);
    el.title = o.yukleniyor ? ad + ': arşivden oylar okunuyor…'
      : ad + ' — arşivde ' + o.iyi + ' beğeni (rated good), ' + o.kotu + ' kötü oy (rated bad)'
        + (o.top !== undefined ? ', toplam ' + o.top + ' sohbet' : '');
  }

  // ==================== GEÇMİŞ (otomatik sohbet kaydı) ====================
  // Açık sohbetin mesajları birkaç saniyede bir arka planda okunur ve biriktirilir (klavye / fare gerekmez).
  // Sohbet bitince (Archived / left the chat / listeden kalkınca) metni "ks_gecmis_....txt" olarak
  // İndirilenler klasörüne kaydedilir; Kısayol programı oradan alıp gecmis\ klasörüne taşır.
  // Kim yazdı: sohbet akışında SOLA yaslı = üye, SAĞA yaslı = sen, ortada = sistem.
  const GECMIS_ANAHTAR = 'ksGecmis_v1';
  let gecmis = {};
  try { gecmis = JSON.parse(localStorage.getItem(GECMIS_ANAHTAR) || '{}'); } catch (e) { gecmis = {}; }
  const gecmisKaydet = () => { try { localStorage.setItem(GECMIS_ANAHTAR, JSON.stringify(gecmis)); } catch (e) {} };
  // ---- sohbet okuma (ortak: sayaç kodu ve konsol kodu aynı yöntemi kullanır) ----
  const G_SAAT_RE = /^(\d{1,2}[:.]\d{2})(\s?[AP]M)?$/i;
  const G_ATLA_RE = /^(read|delivered|sent|seen|okundu|iletildi|gönderildi|görüldü|typing…?|yazıyor…?|new messages?|yeni mesaj(lar)?|add tag|etiket ekle)$/i;
  // sohbet LİSTESİ / Details paneli olduğunu gösteren yazılar (bunlar sohbet akışı değil)
  const G_PANEL_RE = /^(general info|chat info|pre-chat form|details|visited pages)$/i;
  const G_LISTE_RE = /^(agent:.*|general info|chat info|pre-chat form|search in archives.*|details|visited pages|my chats.*|newest|add filter|\d[\d,.]* chats)$|\b(seconds?|minutes?|hours?|days?) ago$/i;
  const gMetin = el => (el && (el.innerText || el.textContent) || '').trim();

  function gYapraklar(kok, sinir) {
    const sonuc = [];
    const w = document.createTreeWalker(kok, NodeFilter.SHOW_ELEMENT);
    let n;
    while ((n = w.nextNode()) && sonuc.length < (sinir || 5000)) {
      if (n.childElementCount !== 0) continue;
      const t = gMetin(n);
      if (t) sonuc.push(n);
    }
    return sonuc;
  }

  // sohbet akışı: kaydırılabilir kutular arasında "iki taraflı konuşma" puanı en yüksek olan
  // (sohbet listesi ve Details paneli "Agent:", "minutes ago", "General info" gibi yazılardan elenir)
  function gAkisBul() {
    let en = null, enPuan = 0;
    for (const el of document.querySelectorAll('div, section, ul, main, ol')) {
      const r = el.getBoundingClientRect();
      if (r.height < 200 || r.width < 150) continue;   // konsol açıkken sohbet alanı daralır
      if (!/(auto|scroll)/.test(getComputedStyle(el).overflowY)) continue;
      const orta = r.left + r.width / 2;
      let uzun = 0, sol = 0, sag = 0, ceza = 0;
      for (const y of gYapraklar(el, 1500)) {
        const t = gMetin(y);
        // liste işaretleri (Agent:, "5 minutes ago", My chats…) ağır ceza; Details paneli başlıkları
        // (Pre-chat form, General info…) hafif ceza — çünkü "Pre-chat form" sohbet akışında da görünür
        if (G_LISTE_RE.test(t)) { ceza += G_PANEL_RE.test(t) ? 0.16 : 1; continue; }
        if (t.length < 12) continue;
        uzun++;
        const yr = y.getBoundingClientRect();
        if (yr.left + yr.width / 2 < orta) sol++; else sag++;
      }
      const puan = uzun + Math.min(sol, sag) * 3 - ceza * 25;
      if (puan > enPuan) { en = el; enPuan = puan; }
    }
    return en;
  }

  // açık sohbetin üye / temsilci adı: canlı sohbette başlık = üye adı, arşivde "Üye and Temsilci"
  function gSohbetAdlari(akis) {
    let baslik = '';
    const h = document.querySelector('[class*="heading-sm"].privacy-masker, [class*="heading"] .privacy-masker');
    if (h) baslik = gMetin(h);
    if (!baslik && akis) {                                   // akışın hemen üstündeki başlık yazısı
      // düğme / bağlantı / durum yazıları ("Start accepting chats" gibi) başlık sayılmaz;
      // adaylardan yazısı en büyük olan, eşitse akışa en yakın olan seçilir
      const UI_RE = /accepting chats|not accepting|go online|go offline|^(online|offline|away|busy)$|sohbet kabul|çevrim(içi|dışı)/i;
      const ar = akis.getBoundingClientRect();
      let en = null;
      for (const y of gYapraklar(document.body, 4000)) {
        const r = y.getBoundingClientRect();
        if (!(r.bottom <= ar.top + 4 && r.bottom > ar.top - 120 && r.left >= ar.left - 30 && r.left < ar.left + ar.width * 0.6)) continue;
        if (y.closest('button, a, [role="button"], [role="switch"], [role="menuitem"], input, select')) continue;
        const t = gMetin(y);
        if (t.length < 2 || t.length > 80 || G_LISTE_RE.test(t) || UI_RE.test(t)) continue;
        const boy = parseFloat(getComputedStyle(y).fontSize) || 0;
        if (!en || boy > en.boy + 0.5 || (Math.abs(boy - en.boy) <= 0.5 && r.bottom > en.alt)) en = { t, boy, alt: r.bottom };
      }
      if (en) baslik = en.t;
    }
    const m = baslik.match(/^(.+?)\s+(?:and|ve|&)\s+(.+)$/i);
    return m ? { uye: m[1].trim(), temsilci: m[2].trim() } : { uye: baslik, temsilci: '' };
  }

  // akıştaki mesajlar: SOLA yaslı = üye, SAĞA yaslı = sen, ortada = sistem
  function gMesajlar(akis, adlar) {
    if (!akis) return [];
    const ar = akis.getBoundingClientRect();
    const etiketler = new Set([adlar.uye, adlar.temsilci].filter(Boolean));
    const yap = [];
    for (const n of gYapraklar(akis)) {
      const t = gMetin(n);
      if (G_ATLA_RE.test(t) || /^[A-ZÇĞİÖŞÜ]{1,2}$/.test(t)) continue;
      if (n.closest('button, [role="button"], textarea, [contenteditable="true"], .ks-sayac, .ks-dk, .ks-oy')) continue;
      const r = n.getBoundingClientRect();
      if (r.width === 0 || r.height === 0) continue;
      yap.push({ t, r, saat: G_SAAT_RE.test(t), etiket: etiketler.has(t) });
    }
    const kim = r => {
      const sol = r.left - ar.left, sag = ar.right - r.right;
      if (r.width < ar.width * 0.85 && Math.abs(sol - sag) < ar.width * 0.12 && sol > ar.width * 0.15) return 'SİSTEM';
      return sol <= sag ? 'ÜYE' : 'SEN';
    };
    const mesajlar = [];
    let son = null;
    for (const y of yap) {
      if (y.saat) { if (son && !son.saat) son.saat = y.t.replace('.', ':'); continue; }
      const k = kim(y.r);
      if (y.etiket) {                       // balonun üstündeki gönderen adı yazılmaz; balonun İÇİNDEYSE (ör. form cevabı) metin olarak kalır
        if (son && son.kim === k && y.r.top - son.alt < 14) { son.satir.push(y.t); son.alt = y.r.bottom; }
        continue;
      }
      if (son && son.kim === k && y.r.top - son.alt < 14) { son.satir.push(y.t); son.alt = y.r.bottom; }
      else { son = { kim: k, satir: [y.t], alt: y.r.bottom, saat: '' }; mesajlar.push(son); }
    }
    // balonun üstündeki gönderen adı (ör. "Nehir") mesaja karışmasın: aynı taraftaki birden çok mesajın
    // ilk satırı olarak tekrar eden kısa tek kelimeler silinir
    const say = {};
    for (const m of mesajlar) if (m.satir.length > 1 && /^[^\s.,!?:;]{2,25}$/.test(m.satir[0])) say[m.kim + '|' + m.satir[0]] = (say[m.kim + '|' + m.satir[0]] || 0) + 1;
    for (const m of mesajlar) if (m.satir.length > 1 && say[m.kim + '|' + m.satir[0]] >= 2) m.satir.shift();
    return mesajlar.map(m => ({ kim: m.kim, saat: m.saat, yazi: m.satir.join('\n') })).filter(m => m.yazi);
  }

  // sohbeti "KS_GECMIS_V1" biçiminde metne çevirir (Kısayol programı bunu okuyup düzenler)
  function gMetneCevir(ad, mesajlar, bas) {
    const satir = ['KS_GECMIS_V1', 'uye\t' + ad, 'zaman\t' + new Date().toLocaleString('tr-TR')];
    if (bas) satir.push('baslangic\t' + new Date(bas).toLocaleString('tr-TR'));
    for (const m of mesajlar) satir.push('m\t' + m.kim + '\t' + m.saat + '\t' + m.yazi.replace(/\t/g, ' ').replace(/\n/g, '\\n'));
    return satir.join('\n');
  }

  let akisOnbellek = null, akisZaman = 0;
  function sohbetAkisi() {
    if (akisOnbellek && akisOnbellek.isConnected && Date.now() - akisZaman < 15000 && akisOnbellek.getBoundingClientRect().height > 0)
      return akisOnbellek;
    akisOnbellek = gAkisBul(); akisZaman = Date.now();
    return akisOnbellek;
  }

  // açık sohbetin yeni mesajlarını kayda ekler
  function gecmisTopla() {
    const akis = sohbetAkisi();
    const adlar = gSohbetAdlari(akis), ad = adlar.uye;
    if (!ad) return;
    const yeni = gMesajlar(akis, adlar);
    if (!yeni.length) return;
    const k = gecmis[ad] || (gecmis[ad] = { bas: Date.now(), mesajlar: [] });
    const anahtar = m => m.kim + '|' + m.saat + '|' + m.yazi;
    const var_ = new Set(k.mesajlar.map(anahtar));
    let eklendi = false;
    for (const m of yeni) {
      const a = anahtar(m);
      if (var_.has(a)) continue;
      var_.add(a); k.mesajlar.push(m); eklendi = true;
    }
    if (k.mesajlar.length > 600) k.mesajlar = k.mesajlar.slice(-600);
    if (eklendi) { k.son = Date.now(); gecmisKaydet(); }
  }

  // sohbet bitti: metni dosya olarak indir (İndirilenler), kaydı sil
  function gecmisBitir(ad) {
    if (!gecmis[ad]) return;
    if (gSohbetAdlari(sohbetAkisi()).uye === ad) gecmisTopla();   // son mesajları da al
    const k = gecmis[ad];
    delete gecmis[ad];
    gecmisKaydet();
    if (!k.mesajlar.length || !k.mesajlar.some(m => m.kim === 'ÜYE')) return;
    dosyaIndir('ks_gecmis_', ad, gMetneCevir(ad, k.mesajlar, k.bas));
    console.log('%c[Kısayol] Geçmiş kaydedildi: ' + ad + ' (' + k.mesajlar.length + ' mesaj)', 'color:#2e7d32');
  }

  // metni dosya olarak tarayıcının İndirilenler klasörüne kaydeder
  function dosyaIndir(onek, ad, icerik) {
    const d = new Date(), iki = x => String(x).padStart(2, '0');
    const dosya = onek + d.getFullYear() + '-' + iki(d.getMonth() + 1) + '-' + iki(d.getDate()) + '_' + iki(d.getHours()) + '-' + iki(d.getMinutes()) + '-' + iki(d.getSeconds())
      + '_' + ad.replace(/[\\/:*?"<>|\s]+/g, '_').slice(0, 40) + '.txt';
    try {
      const url = URL.createObjectURL(new Blob([icerik], { type: 'text/plain;charset=utf-8' }));
      const a = document.createElement('a');
      a.href = url; a.download = dosya; a.style.display = 'none';
      document.body.appendChild(a); a.click(); a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 10000);
    } catch (e) {}
  }

  // ELLE: Kısayol programı "Açık sohbeti oku" deyince Ctrl+Alt+Shift+G gönderir (konsol açılmaz).
  // Açık sohbet (canlı ya da ARŞİV) en üste kaydırılıp tamamı okunur, "ks_gecmis_elle_...txt" indirilir.
  async function gecmisElle() {
    const akis = gAkisBul();
    const adlar = gSohbetAdlari(akis);
    let mesajlar = [];
    if (akis) {
      const eski = akis.scrollTop;
      for (let i = 0; i < 6; i++) {
        const once = akis.scrollHeight;
        akis.scrollTop = 0;
        await new Promise(r => setTimeout(r, 700));
        if (akis.scrollHeight === once) break;
      }
      mesajlar = gMesajlar(akis, adlar);
      akis.scrollTop = eski;
    }
    dosyaIndir('ks_gecmis_elle_', adlar.uye || 'Uye', gMetneCevir(adlar.uye || 'Üye', mesajlar));
  }
  document.addEventListener('keydown', e => {
    if (e.ctrlKey && e.altKey && e.shiftKey && e.code === 'KeyG') {
      if (window.__ksSayacSahip !== BENIM) return;
      e.preventDefault(); e.stopPropagation();
      gecmisElle();
    }
  }, true);

  // ÖNERİ: Kısayol programı "Kayıp yaşayan üyeler için" deyince Ctrl+Alt+Shift+O gönderir.
  // Açık sohbetin (canlı ya da arşiv) mesajları okunur ve PANOYA "KS_SOHBET_V1 ..." olarak konur;
  // program panodan alıp öneri yapar, sonra panonun eski hâlini geri koyar. Hiçbir yere gönderilmez.
  function panoyaYaz(metin, ad) {
    // 1) "kopyala" olayıyla (izin istemez, odağı bozmaz). Pencerenin EN BAŞINDA yakalanır:
    //    LiveChat'in kendi kopyalama dinleyicisi araya giremesin
    let oldu = false;
    const kopya = ev => { try { ev.clipboardData.setData('text/plain', metin); ev.preventDefault(); ev.stopImmediatePropagation(); oldu = true; } catch (e) {} };
    window.addEventListener('copy', kopya, true);
    let komut = false;
    try { komut = document.execCommand('copy'); } catch (e) {}
    window.removeEventListener('copy', kopya, true);
    olay('öneri: pano', oldu ? 'kopyala olayı ile yazıldı' : 'kopyala olayı olmadı (komut: ' + komut + ', odak: ' + document.hasFocus() + ')');
    if (oldu) return;
    // 2) tarayıcının pano izni; o da olmazsa 3) İndirilenler'e dosya (program oradan da alır)
    const indir = () => { olay('öneri: pano', 'dosya olarak indirildi'); dosyaIndir('ks_sohbet_', ad || 'Uye', metin); };
    try {
      navigator.clipboard.writeText(metin).then(() => olay('öneri: pano', 'izinle yazıldı')).catch(h => { olay('öneri: pano', 'izin yok: ' + h); indir(); });
    } catch (e) { indir(); }
  }
  document.addEventListener('keydown', e => {
    if (!(e.ctrlKey && e.altKey && e.shiftKey && e.code === 'KeyO')) return;
    if (window.__ksSayacSahip !== BENIM) return;
    e.preventDefault(); e.stopPropagation();
    let metin;
    try {
      const akis = gAkisBul();
      const adlar = gSohbetAdlari(akis);
      const mesajlar = akis ? gMesajlar(akis, adlar) : [];
      const kimlik = acikKimlik() || adlar.uye || '';
      olay('öneri: okundu', (adlar.uye || '?') + ', ' + mesajlar.length + ' mesaj' + (akis ? '' : ' (akış YOK)'));
      metin = 'KS_SOHBET_V1\nkimlik\t' + kimlik + '\n' + gMetneCevir(adlar.uye || 'Üye', mesajlar).split('\n').slice(1).join('\n')
        + (akis ? '' : '\nhata\tSohbet akışı bulunamadı');
      panoyaYaz(metin, adlar.uye);
    } catch (h) {
      olay('öneri: HATA', String(h && h.message || h));
      console.log('%c[Kısayol] Öneri için sohbet okunamadı: ' + (h && h.message), 'color:#c62828');
      try { panoyaYaz('KS_SOHBET_V1\nkimlik\t\nhata\t' + String(h && h.message || h), ''); } catch (e2) {}
    }
  }, true);
  // bazı durumlarda tuş olayı pencereye doğrudan gelir (odak hiçbir öğede değilken): orada da dinle
  window.addEventListener('keydown', e => {
    if (e.target !== window) return;                                   // document'a gelenler zaten yukarıda işleniyor
    if (!(e.ctrlKey && e.altKey && e.shiftKey && e.code === 'KeyO')) return;
    document.dispatchEvent(new KeyboardEvent('keydown', { ctrlKey: true, altKey: true, shiftKey: true, code: 'KeyO', key: 'O', bubbles: true }));
  }, true);

  // 2 saatten eski, bitmemiş kayıtlar (sayfa yenilenmiş / sohbet kaybolmuş) da kaydedilip temizlenir
  function gecmisEskileri() {
    for (const ad in gecmis) if (Date.now() - (gecmis[ad].son || gecmis[ad].bas) > 2 * 3600 * 1000) gecmisBitir(ad);
  }

  // ⏱ ikinci kez basılınca eski kopya kendini durdurur (çift sayaç / çift kayıt olmasın)
  const BENIM = Date.now() + '_' + Math.random();
  window.__ksSayacSahip = BENIM;
  let tur = 0;
  // güvenlik: odak bir şekilde gizli arşiv sayfasına geçtiyse geri al
  function odakGeriAl() {
    const a = document.activeElement;
    if (a && a.tagName === 'IFRAME' && a.inert) { try { a.blur(); } catch (e) {} try { window.focus(); } catch (e) {} }
  }
  window.addEventListener('focusin', odakGeriAl, true);
  // arşiv sayfalarını önceden hazırla (üye gelince beklenmesin)
  setTimeout(() => { try { arsivCercevesi('rated_good'); arsivCercevesi('rated_bad'); arsivCercevesi(''); } catch (e) {} }, 4000);
  const zamanlayici = setInterval(() => {
    if (window.__ksSayacSahip !== BENIM) { clearInterval(zamanlayici); return; }
    guncelle();
    odakGeriAl();
    if (tur % 2 === 0) { try { oyAdOgren(satirlar().map(r => Object.assign(r, { kapali: satirKapali(r.satir) }))); } catch (e) {} }
    // sekme başlığına işaret: Kısayol programı sayacın (ve sürümünün) yüklü olduğunu buradan anlar
    if (!document.title.includes('⏱' + SURUM)) document.title = document.title.replace(/\s*⏱[\d.]+$/, '') + ' ⏱' + SURUM;
    if (++tur % 3 === 0) { try { gecmisTopla(); } catch (e) {} }
    if (tur % 300 === 0) { try { gecmisEskileri(); } catch (e) {} }
  }, 1000);
  console.log('%c[Kısayol] LiveChat cevap süresi sayacı çalışıyor', 'color:#2e7d32;font-weight:bold');

  // teşhis: konsolda  ksSayacTeshis()  yaz
  window.ksSayacTeshis = () => ({ surum: SURUM, oylar, kullaniciAdlari, sutun: (() => { const c = listeSutunu(); if (!c) return null; const r = c.getBoundingClientRect(); return c.tagName + '.' + (c.className || '').toString().slice(0, 40) + ' ' + Math.round(r.left) + ',' + Math.round(r.width) + 'x' + Math.round(r.height); })(),
    akis: (() => { const a = gAkisBul(); if (!a) return null; const r = a.getBoundingClientRect(); return Math.round(r.left) + ',' + Math.round(r.width) + 'x' + Math.round(r.height); })(), acikSohbet: acikSohbet(), acikKimlik: acikKimlik(), satirlar: satirlar().map(s => s.anahtar + (s.anahtar === s.ad ? '' : ' (' + s.ad + ')')), kayit, olaylar, gecmis });
})();
