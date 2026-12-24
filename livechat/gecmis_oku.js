// Kısayol programı — "Geçmiş" (YEDEK yol, konsoldan): LiveChat'te AÇIK olan sohbetin (canlı ya da arşiv)
// mesajlarını okur, sonucu panoya koyar. Normalde gerek yok: sayaç kodu yüklüyse program
// Ctrl+Alt+Shift+G ile konsolsuz okur. Hiçbir yere gönderilmez; sadece bu bilgisayarın panosuna yazılır.
(async () => {
  const KOPYALA = typeof copy === 'function' ? copy : null;          // DevTools'un copy() komutu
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
      const ar = akis.getBoundingClientRect();
      for (const y of gYapraklar(document.body, 4000)) {
        const r = y.getBoundingClientRect();
        if (r.bottom <= ar.top + 4 && r.bottom > ar.top - 120 && r.left >= ar.left - 30 && r.left < ar.left + ar.width * 0.6) {
          const t = gMetin(y);
          if (t.length >= 2 && t.length <= 80 && !G_LISTE_RE.test(t)) { baslik = t; break; }
        }
      }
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
      if (n.closest('button, [role="button"], textarea, [contenteditable="true"], .ks-sayac, .ks-dk')) continue;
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

  const akis = gAkisBul();
  const adlar = gSohbetAdlari(akis);
  let cikti;
  if (!akis) {
    cikti = 'KS_GECMIS_V1\nuye\t' + adlar.uye + '\nhata\tSohbet akışı bulunamadı (LiveChat\'te bir sohbet açık mı?)';
  } else {
    const eski = akis.scrollTop;
    for (let i = 0; i < 6; i++) {
      const once = akis.scrollHeight;
      akis.scrollTop = 0;
      await new Promise(r => setTimeout(r, 700));
      if (akis.scrollHeight === once) break;
    }
    const mesajlar = gMesajlar(akis, adlar);
    akis.scrollTop = eski;
    cikti = gMetneCevir(adlar.uye || 'Üye', mesajlar);
    if (!mesajlar.length) cikti += '\nhata\tAkışta mesaj bulunamadı';
  }
  if (KOPYALA) KOPYALA(cikti);
  else try { await navigator.clipboard.writeText(cikti); } catch (e) {}
  console.log('%c[Kısayol] Geçmiş okundu', 'color:#2e7d32;font-weight:bold');
})();
