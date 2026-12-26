// Uzantının kendini güncellemesi: Kısayol programı güncellenince bu klasördeki dosyalar değişir.
// Yarım dakikada bir diskteki sürüme bakılır; yeniyse uzantı, ↻ düğmesine basılmış gibi kendini yeniler.
const ALARM = 'surum-bak';
const oku = async dosya => (await fetch(chrome.runtime.getURL(dosya), { cache: 'no-store' })).text();

// diskteki sürüm; dosyalar henüz tam kopyalanmadıysa (manifest yeni, sayaç eski gibi) boş döner
async function disktekiSurum() {
  try {
    const surum = JSON.parse(await oku('manifest.json')).version;
    return (await oku('sayac.js')).includes("SURUM = '" + surum + "'") ? surum : '';
  } catch (e) { return ''; }
}

async function bak() {
  const surum = await disktekiSurum();
  if (!surum || surum === chrome.runtime.getManifest().version) return;
  // kalan dosyalar da yerine konsun, sonra bir daha bakılır
  await new Promise(r => setTimeout(r, 5000));
  if (await disktekiSurum() === surum) chrome.runtime.reload();
}

chrome.alarms.get(ALARM).then(a => { if (!a) chrome.alarms.create(ALARM, { periodInMinutes: 0.5 }); });
chrome.alarms.onAlarm.addListener(a => { if (a.name === ALARM) bak(); });
