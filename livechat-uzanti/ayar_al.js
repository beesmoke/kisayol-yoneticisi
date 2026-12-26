// Sayfanın içinde çalışır: uzantıdan gelen ayarları sayacın okuduğu window.KS_SAYAC_AYAR değişkenine yazar.
// (Sayaç bu değeri her saniye okur; ayar değişince sayfayı yenilemek gerekmez.)
document.addEventListener('ks-sayac-ayar', e => {
  try { window.KS_SAYAC_AYAR = Object.assign({}, window.KS_SAYAC_AYAR, JSON.parse(e.detail)); } catch (h) {}
});
