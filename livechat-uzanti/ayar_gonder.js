// Uzantı tarafında çalışır: kayıtlı ayarları okur, sayfadaki ayar_al.js'e iletir.
function gonder(ayar) {
  document.dispatchEvent(new CustomEvent('ks-sayac-ayar', { detail: JSON.stringify(Object.assign({}, VARSAYILAN, ayar)) }));
}
chrome.storage.local.get('ayar').then(k => gonder(k.ayar));
chrome.storage.onChanged.addListener((degisen, alan) => {
  if (alan === 'local' && degisen.ayar) gonder(degisen.ayar.newValue);
});

// Uzantı kendini yenileyince (arka.js) sayfadaki bu eski kopyanın uzantıyla bağı kopar: sayaca haber verilir,
// o da sohbet listesinin altında "Sayaç güncellendi, F5'e bas" yazısını gösterir.
const bagBak = setInterval(() => {
  if (chrome.runtime && chrome.runtime.id) return;
  clearInterval(bagBak);
  document.dispatchEvent(new CustomEvent('ks-sayac-guncellendi'));
}, 3000);
