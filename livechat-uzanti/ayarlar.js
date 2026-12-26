// Ayar penceresi: seçimler anında kaydedilir ve açık LiveChat sekmesine hemen uygulanır.
const SINIR = 240;                                       // 4:00 (sayaçta sabit)
const SURELER = [30, 60, 90, 120, 150, 180, 210];
// [anahtar, ad, [[frekans Hz, süre sn, gecikme ms], ...]]  (sayac.js içindeki TONLAR ile aynı)
const TONLAR = [
  ['orta', 'Kısa bip (orta)', [[880, 0.25, 0], [880, 0.25, 350]]],
  ['ince', 'Kısa bip (ince)', [[1320, 0.25, 0], [1320, 0.25, 350]]],
  ['kalin', 'Kısa bip (kalın)', [[520, 0.3, 0], [520, 0.3, 380]]],
  ['ding', 'Ding-dong', [[988, 0.35, 0], [784, 0.55, 380]]],
  ['uclu', 'Üçlü yükselen', [[660, 0.18, 0], [880, 0.18, 200], [1175, 0.3, 400]]],
  ['zil', 'Zil (hızlı tekrar)', [[1046, 0.1, 0], [1046, 0.1, 140], [1046, 0.1, 280], [1046, 0.1, 420]]],
  ['kapali', 'Ses yok', []]
];

const $ = id => document.getElementById(id);
const sureYazi = sn => Math.floor(sn / 60) + ':' + String(sn % 60).padStart(2, '0');

for (const sn of SURELER) $('kirmizi').add(new Option(sureYazi(sn), sn));
for (const [anahtar, ad] of TONLAR) $('ton').add(new Option(ad, anahtar));

function yaziGuncelle() {
  const kirmizi = Number($('kirmizi').value), ucuncu = kirmizi + 60;
  $('seviyeYazi').textContent = '%' + $('seviye').value;
  $('dene').disabled = $('ton').value === 'kapali';
  $('aciklama').textContent = 'Son mesajından ' + sureYazi(kirmizi) + (ucuncu < SINIR ? ', ' + sureYazi(ucuncu) : '')
    + ' ve ' + sureYazi(SINIR) + ' sonra ses çalar.';
}

function kaydet() {
  yaziGuncelle();
  chrome.storage.local.set({ ayar: { kirmizi: Number($('kirmizi').value), ton: $('ton').value, seviye: Number($('seviye').value) } });
}

let ses = null;
function dene() {
  ses = ses || new AudioContext();
  const kazanc = 0.4 * Number($('seviye').value) / 100;
  for (const [frekans, sure, gecikme] of TONLAR.find(t => t[0] === $('ton').value)[2]) {
    const o = ses.createOscillator(), g = ses.createGain(), bas = ses.currentTime + gecikme / 1000;
    o.frequency.value = frekans;
    o.connect(g); g.connect(ses.destination);
    g.gain.setValueAtTime(kazanc, bas);
    g.gain.exponentialRampToValueAtTime(0.001, bas + sure);
    o.start(bas); o.stop(bas + sure);
  }
}

chrome.storage.local.get('ayar').then(({ ayar }) => {
  const a = Object.assign({}, VARSAYILAN, ayar);
  $('kirmizi').value = a.kirmizi;
  $('ton').value = a.ton;
  $('seviye').value = a.seviye;
  yaziGuncelle();
  $('kirmizi').addEventListener('change', kaydet);
  $('ton').addEventListener('change', kaydet);
  $('seviye').addEventListener('input', yaziGuncelle);
  $('seviye').addEventListener('change', kaydet);
  $('dene').addEventListener('click', dene);
});
