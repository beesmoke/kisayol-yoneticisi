# -*- coding: utf-8 -*-
"""
Fare Bekçisi
- Pencereden Aktif / Pasif yapılır.
- Aktifken fare belirlenen süre hareket etmezse başlığında "kapat.txt" geçen
  pencere(ler) kapatılır (ör. Not Defteri'nde açık kapat.txt).
- Süre bitince sesli uyarı + bilgi penceresi gösterilir ve program pasife geçer.
- "Uyuma" butonu: ekranda belirlenen bölgeyi Tesseract OCR ile okur.
  Koordinatlar elle yazılabilir ya da fareyle sürükleyerek seçilebilir.
Sadece Windows'ta çalışır.
OCR için gerekenler:  pip install pytesseract pillow   +  Tesseract-OCR programı
"""
import ctypes
import ctypes.wintypes as wt
import importlib
import json
import subprocess
import sys
import os
import re
import shutil
import threading
import time
import tkinter as tk
from tkinter import messagebox, ttk
import winsound

# Ekran ölçekleme (%125, %150 vb.) olsa bile koordinatlar gerçek piksel olsun
try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception:
    try:
        ctypes.windll.user32.SetProcessDPIAware()
    except Exception:
        pass

# ---------------- OCR ayarları ----------------
TESSERACT_YOLU = r"C:\Program Files\Tesseract-OCR\tesseract.exe"
OCR_ARALIK = 10         # otomatik kontrol aralığı (saniye)
OCR_DIL = "tur"          # Türkçe paket yoksa "eng" yap
AYAR_DOSYASI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "uyuma_ayar.json")


def can_sesi():
    """Kapatıldı: tek vuruşluk çan (tiz ses, yavaşça sönen)."""
    for frekans, sure in ((1568, 120), (1568, 90), (1568, 70)):
        winsound.Beep(frekans, sure)


def uyari_sesi():
    """Pencere açık değil: iki kez kalın zil."""
    winsound.Beep(440, 250)
    winsound.Beep(330, 400)


def sesi_cal(fonksiyon):
    # Sesi arka planda çal ki pencere donmasın
    threading.Thread(target=fonksiyon, daemon=True).start()

VARSAYILAN_DAKIKA = 1           # açılışta gelen süre (dakika)
HEDEF = "kapat.txt"              # pencere başlığında aranacak metin
KONTROL_ARALIGI = 1000           # ms

user32 = ctypes.windll.user32
WM_CLOSE = 0x0010
EnumWindowsProc = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)


def fare_konumu():
    p = wt.POINT()
    user32.GetCursorPos(ctypes.byref(p))
    return (p.x, p.y)


class _RECT(ctypes.Structure):
    _fields_ = [("l", ctypes.c_long), ("t", ctypes.c_long), ("r", ctypes.c_long), ("b", ctypes.c_long)]


class _MONITORINFO(ctypes.Structure):
    _fields_ = [("cbSize", wt.DWORD), ("rcMonitor", _RECT), ("rcWork", _RECT), ("dwFlags", wt.DWORD)]


def ekranlar():
    """Tüm monitörlerin çalışma alanları [(sol, üst, sağ, alt), ...] (birincil ekran ilk sırada)."""
    liste = []
    try:
        Proc = ctypes.WINFUNCTYPE(wt.BOOL, wt.HANDLE, wt.HDC, ctypes.POINTER(_RECT), wt.LPARAM)

        def cb(hmon, hdc, rc, _):
            mi = _MONITORINFO()
            mi.cbSize = ctypes.sizeof(_MONITORINFO)
            if user32.GetMonitorInfoW(hmon, ctypes.byref(mi)):
                w = mi.rcWork
                kayit = (w.l, w.t, w.r, w.b)
                if mi.dwFlags & 1:
                    liste.insert(0, kayit)
                else:
                    liste.append(kayit)
            return True

        user32.EnumDisplayMonitors(None, None, Proc(cb), 0)
    except Exception:
        pass
    if not liste:
        liste = [(0, 0, user32.GetSystemMetrics(0), user32.GetSystemMetrics(1))]
    return liste


def sanal_ekran():
    """Bütün monitörleri kapsayan alan: (x, y, genişlik, yükseklik)."""
    g = user32.GetSystemMetrics
    x, y, w, h = g(76), g(77), g(78), g(79)
    if w <= 0 or h <= 0:
        x, y, w, h = 0, 0, g(0), g(1)
    return x, y, w, h


def ekran_goruntusu(ImageGrab, k):
    """Bölge hangi monitörde olursa olsun görüntüyü alır (2./3. ekran dahil)."""
    try:
        return ImageGrab.grab(bbox=k, all_screens=True)
    except TypeError:                     # çok eski Pillow
        return ImageGrab.grab(bbox=k)


def hedef_pencereleri_kapat():
    kapatilan = []

    def cb(hwnd, _):
        if not user32.IsWindowVisible(hwnd):
            return True
        uzunluk = user32.GetWindowTextLengthW(hwnd)
        if uzunluk == 0:
            return True
        buf = ctypes.create_unicode_buffer(uzunluk + 1)
        user32.GetWindowTextW(hwnd, buf, uzunluk + 1)
        if HEDEF.lower() in buf.value.lower():
            user32.PostMessageW(hwnd, WM_CLOSE, 0, 0)
            kapatilan.append(buf.value)
        return True

    user32.EnumWindows(EnumWindowsProc(cb), 0)
    return kapatilan


def ayar_yukle():
    try:
        with open(AYAR_DOSYASI, encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return {"x1": 0, "y1": 0, "x2": 400, "y2": 100}


def ayar_kaydet(veri):
    try:
        with open(AYAR_DOSYASI, "w", encoding="utf-8") as f:
            json.dump(veri, f, ensure_ascii=False, indent=2)
    except Exception:
        pass


class BolgeSecici:
    """Ekranı karartır, fareyle sürükleyerek dikdörtgen seçtirir."""

    def __init__(self, ana, geri_cagir):
        self.geri_cagir = geri_cagir
        self.bas = None
        self.kutu = None

        self.ust = tk.Toplevel(ana)
        self.ust.overrideredirect(True)
        vx, vy, g, y = sanal_ekran()           # 3 monitörün hepsini kapla
        self.ust.geometry(f"{g}x{y}+{vx}+{vy}")
        self.ust.attributes("-alpha", 0.30)
        self.ust.attributes("-topmost", True)

        self.tuval = tk.Canvas(self.ust, bg="black", cursor="cross", highlightthickness=0)
        self.tuval.pack(fill="both", expand=True)
        for (l, t, r, b) in ekranlar():          # yazı her ekranda görünsün
            self.tuval.create_text((l + r) // 2 - vx, t + 40 - vy, fill="white", font=("Segoe UI", 16, "bold"),
                                   text="Okunacak alanı fareyle sürükleyerek seç  •  İptal: ESC")

        self.tuval.bind("<ButtonPress-1>", self.basildi)
        self.tuval.bind("<B1-Motion>", self.surukle)
        self.tuval.bind("<ButtonRelease-1>", self.birakildi)
        self.ust.bind("<Escape>", lambda e: self.bitir(None))
        self.ust.focus_force()

    def basildi(self, e):
        self.bas = (e.x_root, e.y_root)
        self.kutu = self.tuval.create_rectangle(e.x, e.y, e.x, e.y, outline="red", width=3)

    def surukle(self, e):
        if self.kutu:
            x0 = self.bas[0] - self.ust.winfo_rootx()
            y0 = self.bas[1] - self.ust.winfo_rooty()
            self.tuval.coords(self.kutu, x0, y0, e.x, e.y)

    def birakildi(self, e):
        if not self.bas:
            return
        x1, y1 = self.bas
        x2, y2 = e.x_root, e.y_root
        sonuc = (min(x1, x2), min(y1, y2), max(x1, x2), max(y1, y2))
        if sonuc[2] - sonuc[0] < 5 or sonuc[3] - sonuc[1] < 5:
            sonuc = None  # çok küçük, yok say
        self.bitir(sonuc)

    def bitir(self, sonuc):
        self.ust.destroy()
        self.geri_cagir(sonuc)


class Alarm:
    """Yeni sohbet alarmı: ortada koyu renkli bir kart, kenarı kırmızı/turuncu
    yanıp söner. İki düğme:
      DEVAM ET (Enter / Boşluk) -> alarm susar, uyku modu açık kalır; sohbetler bitip yeni sohbet gelince yine çalar
      DURDUR   (Esc)            -> alarm susar ve uyku modu kapanır"""

    ZEMIN = "#15161c"
    KART = "#1f2129"
    YAZI = "#ffffff"
    SOLUK = "#9aa0ad"
    KIRMIZI = "#e53935"
    TURUNCU = "#ff6d00"
    IPUCU_SOHBET = ("Devam et: uyku modu açık kalır, sohbetler bitince sonraki ilk sohbette yine çalar  (Enter)\n"
                    "Durdur: uyku modunu kapatır  (Esc)")
    IPUCU_PAY = ("Devam et: uyku modu açık kalır, yeni talep gelince yine çalar  (Enter)\n"
                 "Durdur: uyku modunu kapatır  (Esc)")

    def __init__(self, ana, sayi, susturuldu, devam=None):
        self.susturuldu = susturuldu
        self.devam_cb = devam
        self.sayi = sayi
        self.caliyor = True
        self.renk = 0
        self.baslangic = time.time()

        # her monitörde bir alarm kartı (3 ekranın hangisine bakarsan bak görürsün)
        self.pencereler, self.zil, self.alt, self.sure, self.basliklar = [], [], [], [], []
        self.ipuclari = []
        for ekran in ekranlar():
            self._kart_kur(ana, ekran)
        self.pen = self.pencereler[0]           # birincil ekrandaki (eski kodla uyum için)

        self.sayi_guncelle(sayi)
        self.pen.after(50, self._one_al)
        threading.Thread(target=self._ses_dongusu, daemon=True).start()
        self._yanip_son()

    def _kart_kur(self, ana, ekran):
        l, t, r, b = ekran
        pen = tk.Toplevel(ana)
        pen.title("YENİ SOHBET!")
        pen.overrideredirect(True)
        pen.attributes("-topmost", True)
        pen.configure(bg=self.KIRMIZI)
        W, H = 640, 380
        pen.geometry(f"{W}x{H}+{l + (r - l - W) // 2}+{t + (b - t - H) // 2}")
        pen.protocol("WM_DELETE_WINDOW", self.sustur)

        # yanıp sönen kalın kenarlık = dış çerçevenin rengi
        ic = tk.Frame(pen, bg=self.KART)
        ic.pack(fill="both", expand=True, padx=8, pady=8)

        ust = tk.Frame(ic, bg=self.KART)
        ust.pack(fill="x", pady=(26, 0))
        zil = tk.Label(ust, text="🔔", font=("Segoe UI Emoji", 44), bg=self.KART, fg="#ffd54f")
        zil.pack()

        baslik = tk.Label(ic, text="YENİ SOHBET VAR", font=("Segoe UI", 30, "bold"),
                          bg=self.KART, fg=self.YAZI)
        baslik.pack(pady=(4, 0))
        self.basliklar.append(baslik)
        alt = tk.Label(ic, font=("Segoe UI", 17, "bold"), bg=self.KART, fg="#ff8a80")
        alt.pack(pady=(2, 0))
        sure = tk.Label(ic, font=("Segoe UI", 10), bg=self.KART, fg=self.SOLUK)
        sure.pack(pady=(2, 16))

        satir = tk.Frame(ic, bg=self.KART)
        satir.pack()

        def dugme(yazi, renk, ustune, komut):
            b = tk.Label(satir, text=yazi, font=("Segoe UI", 17, "bold"),
                         bg=renk, fg=self.YAZI, padx=26, pady=10, cursor="hand2")
            b.pack(side="left", padx=8)
            b.bind("<Button-1>", lambda e: komut())
            b.bind("<Enter>", lambda e: b.config(bg=ustune))
            b.bind("<Leave>", lambda e: b.config(bg=renk))

        dugme("▶  DEVAM ET", "#2e7d32", "#1b5e20", self.devam)
        dugme("■  DURDUR", self.KIRMIZI, "#c62828", self.sustur)

        ipucu = tk.Label(ic, text=self.IPUCU_SOHBET, font=("Segoe UI", 9), bg=self.KART, fg=self.SOLUK,
                         justify="center")
        ipucu.pack(pady=(10, 0))
        self.ipuclari.append(ipucu)

        for tus in ("<Return>", "<space>"):
            pen.bind(tus, lambda e: self.devam())
        pen.bind("<Escape>", lambda e: self.sustur())

        self.pencereler.append(pen)
        self.zil.append(zil)
        self.alt.append(alt)
        self.sure.append(sure)

    def _one_al(self):
        # hepsini öne getir; klavye odağı farenin olduğu ekrandaki kartta olsun
        odak = self.pencereler[0]
        mx, my = fare_konumu()
        for pen in self.pencereler:
            try:
                pen.lift()
                x, y = pen.winfo_rootx(), pen.winfo_rooty()
                for (l, t, r, b) in ekranlar():
                    if l <= x < r and t <= y < b and l <= mx < r and t <= my < b:
                        odak = pen
            except tk.TclError:
                pass
        try:
            odak.focus_force()
        except tk.TclError:
            pass

    def sayi_guncelle(self, sayi):
        self.sayi = sayi
        for alt in self.alt:
            alt.config(text=f"My chats ({sayi})  •  {sayi} sohbet bekliyor")

    def yazi_ayarla(self, baslik, alt_yazi, ipucu=IPUCU_SOHBET):
        """Alarmın başlığını / alt yazısını değiştirir (PayPanel talebi için)."""
        for i in self.ipuclari:
            try:
                i.config(text=ipucu)
            except tk.TclError:
                pass
        for b in self.basliklar:
            try:
                b.config(text=baslik)
            except tk.TclError:
                pass
        for a in self.alt:
            try:
                a.config(text=alt_yazi)
            except tk.TclError:
                pass

    def _ses_dongusu(self):
        """Seçilen alarm sesini (uyku/alarm_*.wav) susturulana kadar döngüde çalar.
        Dosya yoksa eski bip sesine döner."""
        klasor = os.path.dirname(os.path.abspath(__file__))
        try:
            ayar = ayar_yukle()
            secim = str(ayar.get("alarm_sesi", "bip"))
            if "ses_seviye" not in ayar:         # eski ayar (sert siren) -> yumuşak zile geç
                secim = "bip"
        except Exception:
            secim = "bip"
        dosya = os.path.join(klasor, os.path.basename(secim))
        if secim != "bip" and os.path.exists(dosya):
            try:
                giris = dosya[:-4] + "_giris.wav"   # varsa: önce ~30 sn yavaşça artan giriş
                if os.path.exists(giris):
                    import wave
                    with wave.open(giris) as w:
                        uzunluk = w.getnframes() / float(w.getframerate())
                    winsound.PlaySound(giris, winsound.SND_FILENAME | winsound.SND_ASYNC)
                    bitis = time.time() + uzunluk
                    while self.caliyor and time.time() < bitis:
                        time.sleep(0.1)
                    if not self.caliyor:
                        winsound.PlaySound(None, 0)
                        return
                winsound.PlaySound(dosya, winsound.SND_FILENAME | winsound.SND_ASYNC | winsound.SND_LOOP)
                while self.caliyor:
                    time.sleep(0.2)
                winsound.PlaySound(None, 0)
                return
            except RuntimeError:
                pass
        while self.caliyor:                      # ilk zil: bip bip (varsayılan)
            winsound.Beep(1800, 250)
            if not self.caliyor:
                break
            winsound.Beep(900, 250)

    def _yanip_son(self):
        if not self.caliyor:
            return
        try:
            self.renk ^= 1
            kenar = self.KIRMIZI if self.renk else self.TURUNCU
            gecen = int(time.time() - self.baslangic)
            yazi = f"{gecen // 60:02d}:{gecen % 60:02d} süredir çalıyor  •  {time.strftime('%H:%M')}"
            for pen, zil, sure in zip(self.pencereler, self.zil, self.sure):
                try:
                    pen.configure(bg=kenar)
                    zil.config(fg="#ffd54f" if self.renk else "#ffffff")
                    sure.config(text=yazi)
                    if pen.winfo_viewable():
                        pen.lift()
                except tk.TclError:
                    pass
            self.pen.after(450, self._yanip_son)
        except tk.TclError:
            pass

    def kapat(self):
        self.caliyor = False
        try:
            winsound.PlaySound(None, 0)
        except Exception:
            pass
        for pen in self.pencereler:
            try:
                pen.destroy()
            except tk.TclError:
                pass

    def sustur(self):
        if not self.caliyor:
            return
        self.kapat()
        self.susturuldu(self.sayi)

    def devam(self):
        """Alarmı sustur ama uyku modu çalışmaya devam etsin."""
        if not self.caliyor:
            return
        self.kapat()
        if self.devam_cb:
            self.devam_cb(self.sayi)
        else:
            self.susturuldu(self.sayi)


class UyumaPenceresi:
    """Koordinat girme / seçme, OCR ile okuma ve 10 sn'de bir otomatik kontrol."""

    def __init__(self, ana):
        self.ana = ana
        self.onizleme_resmi = None
        self.moduller = None          # (ImageGrab, ImageTk, pytesseract)
        self.izleniyor = False        # sürekli kontrol açık mı
        self.kalan = 0                # sonraki kontrole kalan saniye
        self.ocr_calisiyor = False
        self.bekleyen_sonuc = None    # arka plandan gelen OCR metni
        self.zamanlayici = None
        self.alarm = None             # çalan alarm penceresi

        self.pen = tk.Toplevel(ana)
        self.pen.title("Uyuma - OCR Bölgesi (Sürüm 5)")
        self.pen.attributes("-topmost", True)
        self.pen.resizable(False, False)
        self.pen.protocol("WM_DELETE_WINDOW", self.kapat)

        ayar = ayar_yukle()

        # --- Koordinat girişleri ---
        kutu = tk.LabelFrame(self.pen, text=" Kontrol edilecek koordinatlar ",
                             font=("Segoe UI", 10, "bold"), padx=10, pady=8)
        kutu.pack(padx=12, pady=(12, 6), fill="x")

        self.degerler = {}
        etiketler = [("x1", "Sol (X1):"), ("y1", "Üst (Y1):"),
                     ("x2", "Sağ (X2):"), ("y2", "Alt (Y2):")]
        for i, (anahtar, yazi) in enumerate(etiketler):
            satir, sutun = divmod(i, 2)
            tk.Label(kutu, text=yazi, font=("Segoe UI", 10)).grid(
                row=satir, column=sutun * 2, sticky="e", padx=(0, 4), pady=3)
            d = tk.StringVar(value=str(ayar.get(anahtar, 0)))
            tk.Entry(kutu, textvariable=d, width=7, justify="center",
                     font=("Segoe UI", 10)).grid(row=satir, column=sutun * 2 + 1,
                                                 padx=(0, 14), pady=3)
            self.degerler[anahtar] = d

        # --- Kayıtlı konumlar ---
        kayit = tk.LabelFrame(self.pen, text=" Kayıtlı konumlar ",
                              font=("Segoe UI", 10, "bold"), padx=10, pady=8)
        kayit.pack(padx=12, pady=6, fill="x")

        tk.Label(kayit, text="Seç:", font=("Segoe UI", 10)).grid(row=0, column=0, sticky="e")
        self.secili_konum = tk.StringVar()
        self.konum_listesi = ttk.Combobox(kayit, textvariable=self.secili_konum,
                                          state="readonly", width=22, font=("Segoe UI", 10))
        self.konum_listesi.grid(row=0, column=1, padx=6, pady=3, sticky="w")
        self.konum_listesi.bind("<<ComboboxSelected>>", lambda e: self.konum_yukle())
        tk.Button(kayit, text="Sil", width=6, font=("Segoe UI", 9),
                  command=self.konum_sil).grid(row=0, column=2, padx=2)

        tk.Label(kayit, text="Ad:", font=("Segoe UI", 10)).grid(row=1, column=0, sticky="e")
        self.konum_adi = tk.StringVar()
        tk.Entry(kayit, textvariable=self.konum_adi, width=25,
                 font=("Segoe UI", 10)).grid(row=1, column=1, padx=6, pady=3, sticky="w")
        tk.Button(kayit, text="Kaydet", width=6, font=("Segoe UI", 9),
                  command=self.konum_kaydet).grid(row=1, column=2, padx=2)

        self.konumlar_yenile(ayar.get("secili", ""))

        # --- Butonlar ---
        butonlar = tk.Frame(self.pen)
        butonlar.pack(pady=6)
        tk.Button(butonlar, text="Ekrandan Seç", width=13, font=("Segoe UI", 10),
                  command=self.ekrandan_sec).pack(side="left", padx=4)
        tk.Button(butonlar, text="Kaydet", width=9, font=("Segoe UI", 10),
                  command=self.kaydet).pack(side="left", padx=4)
        tk.Button(butonlar, text="OCR ile Oku", width=12, font=("Segoe UI", 10, "bold"),
                  bg="#1565c0", fg="white", command=self.oku).pack(side="left", padx=4)

        # --- Sürekli kontrol ---
        izle = tk.LabelFrame(self.pen, text=f" Otomatik kontrol ({OCR_ARALIK} sn'de bir) ",
                             font=("Segoe UI", 10, "bold"), padx=10, pady=6)
        izle.pack(padx=12, pady=6, fill="x")
        self.izle_buton = tk.Button(izle, text="Başlat", width=10,
                                    font=("Segoe UI", 10, "bold"),
                                    bg="#2e7d32", fg="white", command=self.izle_degistir)
        self.izle_buton.pack(side="left")
        self.geri_sayim = tk.Label(izle, text="Kapalı", font=("Segoe UI", 14, "bold"),
                                   fg="gray", width=6)
        self.geri_sayim.pack(side="left", padx=10)
        self.son_kontrol = tk.Label(izle, text="", font=("Segoe UI", 9), fg="gray")
        self.son_kontrol.pack(side="left")

        # --- Önizleme ve sonuç ---
        tk.Label(self.pen, text="Güncel ekran görüntüsü:", font=("Segoe UI", 10, "bold"),
                 anchor="w").pack(fill="x", padx=12, pady=(6, 0))
        self.onizleme = tk.Label(self.pen, text="(önizleme burada görünecek)",
                                 fg="gray", font=("Segoe UI", 9), relief="groove")
        self.onizleme.pack(padx=12, pady=(2, 4))

        # Tek satırlık durum bilgisi (My chats sayısı, hatalar vb.)
        self.durum = tk.Label(self.pen, text="", font=("Segoe UI", 11, "bold"),
                              wraplength=400, justify="center")
        self.durum.pack(padx=12, pady=(4, 12))

    # ---------------- Yardımcılar ----------------
    def yaz(self, yazi, renk="black"):
        self.durum.config(text=yazi[-300:], fg=renk)

    def koordinatlar(self, sessiz=False):
        try:
            x1, y1, x2, y2 = (int(self.degerler[k].get()) for k in ("x1", "y1", "x2", "y2"))
        except ValueError:
            if not sessiz:
                messagebox.showerror("Hatalı değer", "Koordinatlara sadece tam sayı yazılmalı.",
                                     parent=self.pen)
            return None
        if x2 <= x1 or y2 <= y1:
            if not sessiz:
                messagebox.showerror("Hatalı değer", "X2, X1'den; Y2, Y1'den büyük olmalı.",
                                     parent=self.pen)
            return None
        return x1, y1, x2, y2

    # ---------------- Kayıtlı konumlar ----------------
    def konumlar_yenile(self, secilecek=""):
        konumlar = ayar_yukle().get("konumlar", {})
        self.konum_listesi["values"] = list(konumlar)
        self.secili_konum.set(secilecek if secilecek in konumlar else "")

    def konum_kaydet(self):
        ad = self.konum_adi.get().strip() or self.secili_konum.get()
        if not ad:
            messagebox.showwarning("Ad gerekli", "Konuma bir ad yaz (ör. My chats).",
                                   parent=self.pen)
            return
        k = self.koordinatlar()
        if not k:
            return
        ayar = ayar_yukle()
        ayar.setdefault("konumlar", {})[ad] = list(k)
        ayar["secili"] = ad
        ayar.update(dict(zip(("x1", "y1", "x2", "y2"), k)))
        ayar_kaydet(ayar)
        self.konum_adi.set("")
        self.konumlar_yenile(ad)
        self.yaz(f"'{ad}' kaydedildi ✔", "#2e7d32")

    def konum_yukle(self):
        ad = self.secili_konum.get()
        ayar = ayar_yukle()
        k = ayar.get("konumlar", {}).get(ad)
        if not k:
            return
        for anahtar, deger in zip(("x1", "y1", "x2", "y2"), k):
            self.degerler[anahtar].set(str(deger))
        ayar["secili"] = ad
        ayar.update(dict(zip(("x1", "y1", "x2", "y2"), k)))
        ayar_kaydet(ayar)
        self.yaz(f"'{ad}' yüklendi", "#1565c0")

    def konum_sil(self):
        ad = self.secili_konum.get()
        if not ad:
            return
        if not messagebox.askyesno("Sil", f"'{ad}' silinsin mi?", parent=self.pen):
            return
        ayar = ayar_yukle()
        ayar.get("konumlar", {}).pop(ad, None)
        ayar["secili"] = ""
        ayar_kaydet(ayar)
        self.konumlar_yenile()

    def kaydet(self, sessiz=False):
        k = self.koordinatlar()
        if k:
            ayar = ayar_yukle()
            ayar.update(dict(zip(("x1", "y1", "x2", "y2"), k)))
            ayar_kaydet(ayar)
            if not sessiz:
                messagebox.showinfo("Kaydedildi", "Koordinatlar kaydedildi.", parent=self.pen)
        return k

    def ekrandan_sec(self):
        self.pen.withdraw()
        self.ana.withdraw()
        self.ana.after(250, lambda: BolgeSecici(self.ana, self.secim_bitti))

    def secim_bitti(self, sonuc):
        if not getattr(self, "ana_gizli", False):   # Kısayol.ahk'den açıldıysa ana pencere gizli kalır
            self.ana.deiconify()
        self.pen.deiconify()
        if sonuc:
            for anahtar, deger in zip(("x1", "y1", "x2", "y2"), sonuc):
                self.degerler[anahtar].set(str(deger))
            self.kaydet(sessiz=True)
            self.oku()

    # ---------------- OCR hazırlığı ----------------
    def ocr_hazirla(self):
        """Kütüphaneleri ve Tesseract'ı kontrol eder. Hazırsa True döner."""
        if self.moduller:
            return True
        try:
            from PIL import ImageGrab, ImageTk
            import pytesseract
        except ImportError:
            if not self.kutuphane_kur():
                return False
            try:
                from PIL import ImageGrab, ImageTk
                import pytesseract
            except ImportError:
                messagebox.showinfo("Yeniden başlat",
                                    "Kurulum bitti. Programı kapatıp tekrar aç.",
                                    parent=self.pen)
                return False

        if os.path.exists(TESSERACT_YOLU):
            pytesseract.pytesseract.tesseract_cmd = TESSERACT_YOLU
        elif not shutil.which("tesseract"):
            messagebox.showerror(
                "Tesseract bulunamadı",
                f"Tesseract programı bulunamadı:\n{TESSERACT_YOLU}\n\n"
                "Kurulu değilse kur, farklı yerdeyse kodun başındaki\n"
                "TESSERACT_YOLU satırını düzelt.", parent=self.pen)
            return False

        self.moduller = (ImageGrab, ImageTk, pytesseract)
        return True

    def kutuphane_kur(self):
        """Eksik kütüphaneleri, programı çalıştıran Python'a kurar."""
        python = sys.executable
        if python.lower().endswith("pythonw.exe"):
            python = python[:-len("pythonw.exe")] + "python.exe"
        komut = [python, "-m", "pip", "install", "pytesseract", "pillow"]

        if not messagebox.askyesno(
                "Eksik kütüphane",
                "OCR için gereken kütüphaneler bu Python'da kurulu değil:\n"
                f"{sys.executable}\n\nŞimdi otomatik kurayım mı?\n"
                "(İnternet gerekir, 1-2 dakika sürebilir.)", parent=self.pen):
            return False

        self.yaz("Kuruluyor, lütfen bekle...")
        self.pen.config(cursor="watch")
        self.pen.update()
        try:
            sonuc = subprocess.run(komut, capture_output=True, text=True,
                                   creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
        finally:
            self.pen.config(cursor="")

        if sonuc.returncode != 0:
            self.yaz((sonuc.stdout + sonuc.stderr)[-1500:])
            messagebox.showerror(
                "Kurulum başarısız",
                "Otomatik kurulum olmadı. Komut İstemi'ne (cmd) şunu yapıştır:\n\n"
                f'"{python}" -m pip install pytesseract pillow', parent=self.pen)
            return False

        importlib.invalidate_caches()
        self.yaz("Kurulum tamamlandı ✔")
        return True

    # ---------------- Okuma ----------------
    def ortusen_pencereler(self, k):
        """Bizim pencerelerimizden okunacak bölgenin üstüne gelenleri bulur."""
        sonuc = []
        pencereler = [self.ana, self.pen]
        if self.alarm:
            pencereler.extend(self.alarm.pencereler)
        for p in pencereler:
            if not p.winfo_viewable():
                continue
            px1, py1 = p.winfo_rootx(), p.winfo_rooty()
            px2, py2 = px1 + p.winfo_width(), py1 + p.winfo_height()
            if px1 < k[2] and px2 > k[0] and py1 < k[3] and py2 > k[1]:
                sonuc.append(p)
        return sonuc

    def oku(self):
        """Tek seferlik okuma (butondan veya otomatik kontrolden)."""
        if self.ocr_calisiyor:
            return
        k = self.kaydet(sessiz=True) if not self.izleniyor else self.koordinatlar(sessiz=True)
        if not k or not self.ocr_hazirla():
            return

        # Sadece bölgenin üstünü kapatan pencerelerimizi kısa süre gizle
        gizlenen = self.ortusen_pencereler(k)
        for p in gizlenen:
            p.withdraw()
        if gizlenen:
            self.ana.update()
            self.ana.after(200, lambda: self._ekran_al(k, gizlenen))
        else:
            self._ekran_al(k, gizlenen)

    def _ekran_al(self, k, gizlenen):
        ImageGrab, ImageTk, pytesseract = self.moduller
        try:
            resim = ekran_goruntusu(ImageGrab, k)
        except Exception as hata:
            resim = None
            self.yaz(f"[Ekran görüntüsü alınamadı] {hata}")
        finally:
            for p in reversed(gizlenen):
                p.deiconify()
        if resim is None:
            return

        # Güncel ekran görüntüsünü göster (en fazla 400x200)
        on = resim.copy()
        on.thumbnail((400, 200))
        self.onizleme_resmi = ImageTk.PhotoImage(on)
        self.onizleme.config(image=self.onizleme_resmi, text="")
        self.son_kontrol.config(text="Son kontrol: " + time.strftime("%H:%M:%S"))

        # OCR'ı arka planda yap ki pencere ve geri sayım donmasın
        self.ocr_calisiyor = True
        threading.Thread(target=self._ocr_arka_plan, args=(resim, pytesseract),
                         daemon=True).start()
        self._sonuc_bekle()

    def _ocr_arka_plan(self, resim, pytesseract):
        islem = resim.convert("L")
        islem = islem.resize((islem.width * 2, islem.height * 2))
        try:
            yazi = pytesseract.image_to_string(islem, lang=OCR_DIL)
        except pytesseract.TesseractError:
            try:
                yazi = pytesseract.image_to_string(islem, lang="eng")
            except Exception as hata:
                yazi = f"[OCR hatası] {hata}"
        except Exception as hata:
            yazi = f"[OCR hatası] {hata}"
        self.bekleyen_sonuc = yazi.strip() or "(hiç yazı okunamadı)"

    def _sonuc_bekle(self):
        if not self.pen.winfo_exists():
            return
        if self.bekleyen_sonuc is not None:
            metin = self.bekleyen_sonuc
            self.bekleyen_sonuc = None
            self.ocr_calisiyor = False
            self.chat_kontrol(metin)
        else:
            self.pen.after(100, self._sonuc_bekle)

    # ---------------- My chats kontrolü ----------------
    def chat_sayisi(self, metin):
        """'My chats (3)' içinden 3'ü bulur. Bulamazsa None."""
        m = re.search(r"my\s*chats?\s*[\(\[\{]\s*([0-9oOlI|]+)\s*[\)\]\}]", metin, re.I)
        if not m:
            return None
        # OCR'ın sık karıştırdığı harfleri rakama çevir
        sayi = m.group(1).translate(str.maketrans("oOlI|", "00111"))
        try:
            return int(sayi)
        except ValueError:
            return None

    def chat_kontrol(self, metin):
        sayi = self.chat_sayisi(metin)
        if sayi is None:
            self.yaz("'My chats' okunamadı — koordinatları kontrol et", "#e65100")
            return

        if sayi == 0:
            self.yaz("My chats (0) — sorun yok ✔", "#2e7d32")
            if self.alarm:
                self.alarm.kapat()       # sohbet gittiyse alarmı kendiliğinden sustur
            return

        self.yaz(f"My chats ({sayi}) — YENİ SOHBET!", "#c62828")
        # Her kontrolde 1 veya üstü görülürse alarm çalar.
        # Susturulsa bile sonraki kontrolde hâlâ 1+ ise yeniden çalar.
        if self.alarm:
            self.alarm.sayi_guncelle(sayi)
        else:
            self.alarm = Alarm(self.ana, sayi, self.alarm_susturuldu)

    def alarm_susturuldu(self, sayi):
        self.alarm = None  # sadece şimdilik sustu, sonraki kontrolde tekrar bakılır

    # ---------------- Otomatik kontrol ----------------
    def izle_degistir(self):
        if self.izleniyor:
            self.izleniyor = False
            if self.zamanlayici:
                self.pen.after_cancel(self.zamanlayici)
                self.zamanlayici = None
            self.izle_buton.config(text="Başlat", bg="#2e7d32")
            self.geri_sayim.config(text="Kapalı", fg="gray")
            return

        if not self.kaydet(sessiz=True) or not self.ocr_hazirla():
            return
        self.izleniyor = True
        self.izle_buton.config(text="Durdur", bg="#c62828")
        self.oku()                 # başlarken hemen bir kez oku
        self.kalan = OCR_ARALIK
        self._tik()

    def _tik(self):
        if not self.izleniyor or not self.pen.winfo_exists():
            return
        if self.kalan <= 0:
            self.oku()
            self.kalan = OCR_ARALIK
        self.geri_sayim.config(text=f"{self.kalan} sn", fg="#1565c0")
        self.kalan -= 1
        self.zamanlayici = self.pen.after(1000, self._tik)

    def kapat(self):
        self.izleniyor = False
        if self.zamanlayici:
            try:
                self.pen.after_cancel(self.zamanlayici)
            except Exception:
                pass
        if self.alarm:
            self.alarm.kapat()
        self.pen.destroy()


class Uygulama:
    def __init__(self, root):
        self.root = root
        self.aktif = False
        self.son_konum = fare_konumu()
        self.bosta = 0

        root.title("Fare Bekçisi - Sürüm 5")
        root.minsize(320, 0)
        root.resizable(False, False)
        root.attributes("-topmost", True)

        tk.Label(root, text=f"Fare hareketsiz kalırsa '{HEDEF}' kapatılır.",
                 font=("Segoe UI", 10)).pack(pady=(12, 6))

        # --- Süre ayarı ---
        ayar = tk.Frame(root)
        ayar.pack(pady=(0, 8))
        tk.Label(ayar, text="Süre (dakika):", font=("Segoe UI", 10)).pack(side="left")
        self.dakika = tk.IntVar(value=VARSAYILAN_DAKIKA)
        tk.Spinbox(ayar, from_=1, to=120, width=5, textvariable=self.dakika,
                   font=("Segoe UI", 10), justify="center",
                   command=self.sure_degisti).pack(side="left", padx=6)
        self.dakika.trace_add("write", lambda *_: self.sure_degisti())

        self.durum = tk.Label(root, text="Durum: PASİF", font=("Segoe UI", 12, "bold"), fg="gray")
        self.durum.pack()

        self.sayac = tk.Label(root, text="", font=("Segoe UI", 10))
        self.sayac.pack(pady=4)

        self.buton = tk.Button(root, text="Aktif Et", width=16, font=("Segoe UI", 10, "bold"),
                               bg="#2e7d32", fg="white", command=self.degistir)
        self.buton.pack(pady=(8, 4))

        tk.Button(root, text="Uyuma", width=16, font=("Segoe UI", 10, "bold"),
                  bg="#1565c0", fg="white", command=self.uyuma_ac).pack(pady=(4, 12))
        self.uyuma = None

        self.dongu()

    def uyuma_ac(self):
        # Zaten açıksa öne getir, yoksa yeni aç
        if self.uyuma and self.uyuma.pen.winfo_exists():
            self.uyuma.pen.lift()
        else:
            self.uyuma = UyumaPenceresi(self.root)

    def bekleme_suresi(self):
        try:
            dk = int(self.dakika.get())
        except (tk.TclError, ValueError):
            dk = VARSAYILAN_DAKIKA
        return max(1, dk) * 60

    def sure_degisti(self):
        self.bosta = 0  # süre değişince sayaç baştan başlar

    def degistir(self):
        self.aktif = not self.aktif
        self.bosta = 0
        self.son_konum = fare_konumu()
        if self.aktif:
            self.durum.config(text="Durum: AKTİF", fg="#2e7d32")
            self.buton.config(text="Pasif Et", bg="#c62828")
        else:
            self.durum.config(text="Durum: PASİF", fg="gray")
            self.buton.config(text="Aktif Et", bg="#2e7d32")
            self.sayac.config(text="")

    def dongu(self):
        if self.aktif:
            konum = fare_konumu()
            if konum != self.son_konum:
                self.son_konum = konum
                self.bosta = 0
            else:
                self.bosta += KONTROL_ARALIGI // 1000

            sure = self.bekleme_suresi()
            kalan = max(0, sure - self.bosta)
            self.sayac.config(text=f"Kapatmaya kalan: {kalan // 60:02d}:{kalan % 60:02d}")

            if self.bosta >= sure:
                kapatilan = hedef_pencereleri_kapat()
                self.degistir()  # pasife geç, geri sayım tekrar başlamasın
                if kapatilan:
                    self.sayac.config(text="Kapatıldı ✔")
                    sesi_cal(can_sesi)
                    messagebox.showinfo("Kapatıldı",
                                        f"'{HEDEF}' penceresi kapatıldı.",
                                        parent=self.root)
                else:
                    self.sayac.config(text=f"'{HEDEF}' açık değildi")
                    sesi_cal(uyari_sesi)
                    messagebox.showwarning("Pencere bulunamadı",
                                           f"'{HEDEF}' penceresi açık değil.\n"
                                           "Kapatılacak bir şey bulunamadı.",
                                           parent=self.root)

        self.root.after(KONTROL_ARALIGI, self.dongu)


def sadece_uyuma(root, otomatik_baslat):
    """Eski kullanım: sadece 'Uyuma' penceresini açar (Kısayol.ahk artık --arkaplan kullanıyor)."""
    root.withdraw()
    u = UyumaPenceresi(root)
    u.ana_gizli = True

    def kapat_ve_cik():
        u.kapat()
        root.destroy()

    u.pen.protocol("WM_DELETE_WINDOW", kapat_ve_cik)
    if otomatik_baslat:
        root.after(800, u.izle_degistir)


# ======================================================================
#  KISAYOL.AHK ARKA PLAN MODU  (pencere yok; zamanlama Kısayol.ahk'de)
#   --arkaplan : bekler; Kısayol.ahk "oku.txt" oluşturunca alanı okur,
#                My chats >= 1 ise alarm çalar. "dur.txt" oluşunca kapanır.
#   --oku      : hazırlanınca "hazir.txt" yazar, oku.txt gelince bir kez
#                okur (alarm çalmaz) ve kapanır (Ayarlar'daki deneme için)
#  Sonuçlar:  durum.json (son okuma), son.png (önizleme), calisiyor.pid
# ======================================================================
KLASOR = os.path.dirname(os.path.abspath(__file__))
DURUM_DOSYASI = os.path.join(KLASOR, "durum.json")
# PayPanel: ikinci okuma alanı (px1..py2). Ekranda "yatırım" ya da "çekim" yazısı görünürse alarm çalar.
PAY_DURUM_DOSYASI = os.path.join(KLASOR, "pay_durum.json")
PAY_ONIZLEME_DOSYASI = os.path.join(KLASOR, "son_pay.png")
PAY_RE = re.compile(r"yat[ıi1l|!]?[rn][ıi1l|!]?m|[çc][eé]k[ıi1l|!]m", re.I)   # OCR hatalarına toleranslı
ONIZLEME_DOSYASI = os.path.join(KLASOR, "son.png")
PID_DOSYASI = os.path.join(KLASOR, "calisiyor.pid")
DUR_DOSYASI = os.path.join(KLASOR, "dur.txt")
OKU_DOSYASI = os.path.join(KLASOR, "oku.txt")
HAZIR_DOSYASI = os.path.join(KLASOR, "hazir.txt")


def sil(*dosyalar):
    for d in dosyalar:
        try:
            os.remove(d)
        except OSError:
            pass


NTFY_SONUC = os.path.join(KLASOR, "bildirim_sonuc.txt")


def ntfy_gonder(konu, baslik, mesaj, oncelik=5):
    """Telefona ntfy bildirimi (ntfy.sh, JSON ile — Türkçe karakter sorunsuz)."""
    import urllib.request
    veri = json.dumps({"topic": konu, "title": baslik, "message": mesaj,
                       "priority": oncelik, "tags": ["rotating_light"]}).encode("utf-8")
    istek = urllib.request.Request("https://ntfy.sh", data=veri,
                                   headers={"Content-Type": "application/json"})
    urllib.request.urlopen(istek, timeout=15).read()


def ntfy_arka_plan(konu, baslik, mesaj):
    def gorev():
        try:
            ntfy_gonder(konu, baslik, mesaj)
        except Exception as hata:
            try:
                with open(NTFY_SONUC, "w", encoding="utf-8") as f:
                    f.write(f"hata: {hata}")
            except Exception:
                pass
    threading.Thread(target=gorev, daemon=True).start()


def bildirim_testi():
    """Ayarlar'daki 'Test bildirimi' düğmesi: sonucu bildirim_sonuc.txt'ye yazar."""
    konu = str(ayar_yukle().get("ntfy", "")).strip()
    try:
        if not konu:
            raise ValueError("konu adı boş")
        ntfy_gonder(konu, "🔔 Test – Kısayol uyku modu",
                    "Bu bir deneme bildirimi. Alarm çalınca böyle gelecek.")
        sonuc = "ok"
    except Exception as hata:
        sonuc = f"hata: {hata}"
    with open(NTFY_SONUC, "w", encoding="utf-8") as f:
        f.write(sonuc)


def my_chats_sayisi(metin):
    """'My chats (3)' içinden 3'ü bulur. Bulamazsa None."""
    m = re.search(r"my\s*chats?\s*[\(\[\{]\s*([0-9oOlI|]+)\s*[\)\]\}]", metin, re.I)
    if not m:
        return None
    try:
        return int(m.group(1).translate(str.maketrans("oOlI|", "00111")))
    except ValueError:
        return None


def durum_yaz(**veri):
    veri["zaman"] = time.strftime("%H:%M:%S")
    try:
        gecici = DURUM_DOSYASI + ".tmp"
        with open(gecici, "w", encoding="utf-8") as f:
            json.dump(veri, f, ensure_ascii=False)
        os.replace(gecici, DURUM_DOSYASI)
    except Exception:
        pass


def cekildi_yaz():
    """AHK: ekran görüntüleri alındı, gizlenen pencereleri hemen geri aç."""
    try:
        with open(os.path.join(KLASOR, "cekildi.txt"), "w") as f:
            f.write("1")
    except Exception:
        pass


def pay_durum_yaz(**veri):
    veri["zaman"] = time.strftime("%H:%M:%S")
    try:
        gecici = PAY_DURUM_DOSYASI + ".tmp"
        with open(gecici, "w", encoding="utf-8") as f:
            json.dump(veri, f, ensure_ascii=False)
        os.replace(gecici, PAY_DURUM_DOSYASI)
    except Exception:
        pass


PAY_SAAT_RE = re.compile(r"\b[O0o]\s*[.,:]?\s*(\d{1,2})\s*[/.\-]\s*(\d{1,2})\s+(\d{1,2})\s*[:.]\s*(\d{2})")


def pay_normal(s):
    """OCR karşılaştırması için sade yazı: küçük harf, Türkçe harfler sadeleşir, benzer
    karakterler (l/1/I/|, O/0) birleşir, boşluk ve işaretler atılır."""
    s = s.replace("İ", "i").replace("I", "ı").lower()
    s = s.translate(str.maketrans("ıiİl|!çğöşüo", "111111cgosu0"))
    return re.sub(r"[^a-z0-9]", "", s)


def pay_talepleri(metin):
    """OCR yazısından talep kartlarını çıkarır: [{baslik, saat, tur}]
    Kart = 'Yatırım | ...' / 'Çekim | ...' satırı + altındaki 'O. 25/12 12:37' (açılış saati)."""
    talepler, son = [], None
    for satir in metin.splitlines():
        satir = satir.strip()
        if not satir:
            continue
        kucuk = satir.replace("İ", "i").replace("I", "ı").lower()
        m = PAY_RE.search(kucuk)
        if m and m.start() < 6:                       # satır yatırım / çekim ile başlıyor: yeni kart
            tur = "çekim" if kucuk[m.start()] in "çc" else "yatırım"
            son = {"baslik": pay_normal(satir), "saat": "", "tur": tur}
            talepler.append(son)
            continue
        if son is not None and not son["saat"]:
            ms = PAY_SAAT_RE.search(satir)
            if ms:
                son["saat"] = "%02d/%02d %02d:%s" % (int(ms[1]), int(ms[2]), int(ms[3]), ms[4])
    if not talepler and PAY_RE.search(metin.replace("İ", "i").replace("I", "ı").lower()):
        talepler.append({"baslik": pay_normal(metin)[:40], "saat": "", "tur": "talep"})   # düzen tanınmadı
    return talepler


def pay_hafizada(hafiza, t):
    """t talebi hafızada var mı? (başlık %85 benzer ve açılış saati aynı ya da biri okunamamış)"""
    import difflib
    for h in hafiza:
        if h["saat"] and t["saat"] and h["saat"] != t["saat"]:
            continue
        if h["baslik"] == t["baslik"] or difflib.SequenceMatcher(None, h["baslik"], t["baslik"]).ratio() >= 0.85:
            return h
    return None


def pay_alani(ayar):
    """PayPanel izlenecekse (x1, y1, x2, y2), değilse None."""
    if not ayar.get("pay_aktif"):
        return None
    try:
        k = tuple(int(ayar.get(a, 0)) for a in ("px1", "py1", "px2", "py2"))
    except (TypeError, ValueError):
        return None
    if k[2] <= k[0] + 5 or k[3] <= k[1] + 5:
        return None
    return k


class ArkaPlan:
    def __init__(self, root, surekli):
        self.root = root
        self.surekli = surekli
        self.alarm = None
        self.sonuc = None
        self.calisiyor = False
        self.istek_geldi = False
        self.baslangic = time.time()
        self.son_bildirim = 0
        # alarmın sebebi: LiveChat (yeni sohbet) ve/veya PayPanel (yatırım / çekim talebi)
        self.alarm_lc = False
        self.alarm_pay = False
        self.son_sayi = 0
        self.pay_iste = False          # bu turda PayPanel alanı da okunacak
        self.pay_calisiyor = False
        self.pay_sonuc = None
        self.pay_devam = False
        self.pay_hafiza = []           # görülmüş PayPanel talepleri (sadece bu oturumda, bilgisayarda)
        # OCR (ekran okuma) artık zorunlu değil: AHK sayıyı LiveChat sayfasından okuyup
        # oku.txt'ye "sayi:N" yazabilir. OCR paketleri yoksa sadece o yöntem çalışmaz.
        self.ImageGrab, self.pytesseract, self.ocr_hata = None, None, ""
        try:
            from PIL import ImageGrab
            import pytesseract
            if os.path.exists(TESSERACT_YOLU):
                pytesseract.pytesseract.tesseract_cmd = TESSERACT_YOLU
            elif not shutil.which("tesseract"):
                raise ImportError("Tesseract-OCR programı bulunamadı")
            self.ImageGrab, self.pytesseract = ImageGrab, pytesseract
        except ImportError as hata:
            self.ocr_hata = str(hata) or "pytesseract / pillow kurulu değil"
        if surekli:
            sil(DUR_DOSYASI)
            with open(PID_DOSYASI, "w") as f:
                f.write(str(os.getpid()))
            durum_yaz(durum="basladi", mesaj="İzleme başladı")
            if self.ImageGrab is None and pay_alani(ayar_yukle()):   # AHK başlangıçta bakar
                pay_durum_yaz(durum="kurulum", mesaj="PayPanel için ekran okuma (OCR) kurulu değil: " + self.ocr_hata)
        else:
            with open(HAZIR_DOSYASI, "w") as f:
                f.write("1")
        root.after(100, self.dongu)

    def dongu(self):
        if self.surekli and os.path.exists(DUR_DOSYASI):
            self.cik()
            return
        if not self.surekli and not self.istek_geldi and time.time() - self.baslangic > 25:
            self.cik(sessiz=True)                  # deneme isteği hiç gelmedi
            return
        if self.sonuc is not None:                 # OCR bitti
            sonuc, self.sonuc = self.sonuc, None
            self.calisiyor = False
            self.isle(sonuc)
        if self.pay_sonuc is not None:             # PayPanel OCR bitti
            sonuc, self.pay_sonuc = self.pay_sonuc, None
            self.pay_calisiyor = False
            self.pay_isle(sonuc)
        # LiveChat okuması bittikten sonra PayPanel alanını oku
        if self.pay_iste and not self.calisiyor and not self.pay_calisiyor:
            self.pay_iste = False
            self.pay_yakala()
        if (not self.surekli and self.istek_geldi and not self.calisiyor
                and not self.pay_calisiyor and not self.pay_iste):
            self.cik(sessiz=True)                  # tek seferlik deneme bitti
            return
        if not self.calisiyor and os.path.exists(OKU_DOSYASI):
            try:
                with open(OKU_DOSYASI, encoding="utf-8-sig") as f:
                    istek = f.read().strip()
            except Exception:
                istek = ""
            sil(OKU_DOSYASI)
            self.istek_geldi = True
            if pay_alani(ayar_yukle()):              # PayPanel de izleniyor: bu turda onu da oku
                if self.ImageGrab is None:
                    pay_durum_yaz(durum="hata", mesaj="PayPanel için ekran okuma (OCR) kurulu değil: " + self.ocr_hata)
                else:
                    self.pay_iste = True
            if istek == "paypanel":                  # sadece PayPanel izleniyor: LiveChat'e bakılmaz
                self.lc_birak()
                if not pay_alani(ayar_yukle()):
                    pay_durum_yaz(durum="hata", mesaj="PayPanel alanı seçilmedi")
            elif istek.startswith("sayi:"):            # AHK sayfadan okudu -> ekran görüntüsü yok
                try:
                    n = int(istek[5:])
                    self.isle({"durum": "ok", "metin": f"My chats ({n})  [sayfadan]"})
                except ValueError:
                    pass
            elif istek.startswith("yok:"):           # sayfadan okunamadı, OCR da ayarlı değil
                self.okunamadi()
                durum_yaz(durum="yok", metin="", mesaj="Sayfadan okunamadı: " + istek[4:])
            elif self.ImageGrab is None:
                durum_yaz(durum="hata", mesaj="Ekran okuma (OCR) kullanılamıyor: " + self.ocr_hata)
            else:
                self.yakala()
        self.root.after(150, self.dongu)

    def yakala(self):
        """Ekran görüntüsünü ana iş parçacığında alır (alarm penceresi önce gizlenir)."""
        ayar = ayar_yukle()
        try:
            k = tuple(int(ayar.get(a, 0)) for a in ("x1", "y1", "x2", "y2"))
        except (TypeError, ValueError):
            k = (0, 0, 0, 0)
        if k[2] <= k[0] or k[3] <= k[1]:
            durum_yaz(durum="hata", mesaj="Koordinatlar hatalı (Sağ > Sol, Alt > Üst olmalı)")
            return
        self.calisiyor = True
        gizlenen = []
        if self.alarm:
            try:
                for pen in self.alarm.pencereler:   # sadece okunan bölgenin üstündekileri gizle
                    x, y = pen.winfo_rootx(), pen.winfo_rooty()
                    if x < k[2] and x + pen.winfo_width() > k[0] and y < k[3] and y + pen.winfo_height() > k[1]:
                        pen.withdraw()
                        gizlenen.append(pen)
                self.root.update()
            except tk.TclError:
                pass
        self.root.after(150 if gizlenen else 1, lambda: self._yakala2(k, gizlenen))

    def _yakala2(self, k, gizlenen):
        try:
            resim = ekran_goruntusu(self.ImageGrab, k)
        except Exception as hata:
            resim = None
            self.sonuc = {"durum": "hata", "mesaj": f"Ekran görüntüsü alınamadı: {hata}"}
        if not self.pay_iste:                    # PayPanel de okunacaksa "çekildi" sinyalini o verir
            cekildi_yaz()
        for p in gizlenen:
            try:
                p.deiconify()
                p.lift()
            except tk.TclError:
                pass
        if resim is not None:
            threading.Thread(target=self.oku, args=(resim,), daemon=True).start()

    def oku(self, resim):
        try:
            on = resim.copy()
            on.thumbnail((248, 118))
            on.save(ONIZLEME_DOSYASI)
            islem = resim.convert("L")
            islem = islem.resize((islem.width * 2, islem.height * 2))
            try:
                metin = self.pytesseract.image_to_string(islem, lang=OCR_DIL)
            except self.pytesseract.TesseractError:
                metin = self.pytesseract.image_to_string(islem, lang="eng")
            self.sonuc = {"durum": "ok", "metin": metin.strip()}
        except Exception as hata:
            self.sonuc = {"durum": "hata", "mesaj": f"Okuma hatası: {hata}"}

    def lc_birak(self):
        """LiveChat izlenmiyor: sohbet alarmı çalıyorsa kapat, sohbet takibini sıfırla."""
        self.devam_sayi = None
        self.son_sayi = 0
        if not self.alarm_lc:
            return
        self.alarm_lc = False
        if self.alarm and not self.alarm_pay:
            self.alarm.kapat()
            self.alarm = None
            self.son_bildirim = 0
        else:
            self.alarm_yazisi()

    OKUNAMAMA_SURESI = 60     # sn: bu kadar süre art arda okunamazsa "sohbet kalmadı" sayılır

    def okunamadi(self):
        """'My chats' okunamadı. LiveChat'te hiç sohbet kalmayınca 'My chats' yazısı da kayboluyor.
        Ama sohbet varken de birkaç saniye (en çok ~25 sn) okunamadığı oluyor (sekme değişimi vb.),
        o yüzden ancak 60 sn boyunca ART ARDA okunamazsa 'sohbet yok' sayılır ve DEVAM ET'ten
        sonraki bekleme sıfırlanır (bir sonraki sohbette alarm yine çalar)."""
        simdi = time.time()
        if getattr(self, "okunamama_bas", None) is None:
            self.okunamama_bas = simdi
        if (self.surekli and getattr(self, "devam_sayi", None) is not None
                and simdi - self.okunamama_bas >= self.OKUNAMAMA_SURESI):
            self.devam_sayi = None

    def isle(self, sonuc):
        if sonuc["durum"] != "ok":
            self.okunamadi()
            durum_yaz(**sonuc)
            return
        metin = sonuc["metin"]
        sayi = my_chats_sayisi(metin)
        if sayi is None:
            self.okunamadi()
            durum_yaz(durum="yok", metin=metin[:200], mesaj="'My chats' okunamadı — alanı kontrol et")
            return
        self.okunamama_bas = None                # okundu: okunamama süresi sıfırlanır
        durum_yaz(durum="ok", sayi=sayi, metin=metin[:200],
                  mesaj="My chats (0) — sorun yok" if sayi == 0 else f"My chats ({sayi}) — YENİ SOHBET!")
        if not self.surekli:
            return
        self.son_sayi = sayi
        if sayi == 0:
            self.alarm_lc = False
            if self.alarm and not self.alarm_pay:
                self.alarm.kapat()
                self.alarm = None
                self.son_bildirim = 0
            elif self.alarm:
                self.alarm_yazisi()            # PayPanel alarmı sürüyor
            self.devam_sayi = None         # sohbet kalmadı: bir sonraki sohbette yine çalar
            return
        # "Devam et" dendikten sonra sohbet sayısı 0'a inmeden alarm çalmaz:
        # sohbet varken yenileri (1, 2, 5 ...) gelse de sessiz kalır.
        # Bütün sohbetler bitip (My chats (0)) sonra yeni sohbet gelince yine çalar.
        if not self.alarm_lc and getattr(self, "devam_sayi", None) is not None:
            self.devam_sayi = sayi
            return
        yeni_sebep = not self.alarm_lc
        self.alarm_lc = True
        if self.alarm:
            self.alarm.sayi_guncelle(sayi)
            if yeni_sebep:
                self.son_bildirim = 0      # PayPanel alarmına yeni sohbet eklendi: telefona hemen bildir
        else:
            self.alarm = Alarm(self.root, sayi, self.alarm_susturuldu, self.alarm_devam)
            self.son_bildirim = 0          # yeni alarm: telefona hemen bildir
        self.alarm_yazisi()
        # alarm çaldıkça telefona da bildir (30 sn'de bir tekrar)
        if time.time() - self.son_bildirim >= 30:
            ayar = ayar_yukle()
            konu = str(ayar.get("ntfy", "")).strip()
            if konu and ayar.get("ntfy_aktif", True):     # Admin panelinden kapatılabilir
                ntfy_arka_plan(konu, f"🚨 UYAN! My chats ({sayi})",
                               f"{sayi} yeni sohbet bekliyor – {time.strftime('%H:%M:%S')}")
            self.son_bildirim = time.time()

    def alarm_yazisi(self):
        """Alarmın yazısı sebebe göre: yeni sohbet / PayPanel talebi / ikisi birden."""
        if not self.alarm:
            return
        if self.alarm_lc and self.alarm_pay:
            self.alarm.yazi_ayarla("SOHBET + PAYPANEL",
                                   f"My chats ({self.son_sayi})  •  PayPanel'de yatırım / çekim talebi var")
        elif self.alarm_pay:
            self.alarm.yazi_ayarla("PAYPANEL TALEBİ VAR", "Yatırım / çekim talebi bekliyor", Alarm.IPUCU_PAY)
        else:
            self.alarm.yazi_ayarla("YENİ SOHBET VAR",
                                   f"My chats ({self.son_sayi})  •  {self.son_sayi} sohbet bekliyor")

    def pay_yakala(self):
        """PayPanel alanının görüntüsünü alır (üstündeki alarm kartları bir an gizlenir)."""
        k = pay_alani(ayar_yukle())
        if not k or self.ImageGrab is None:
            cekildi_yaz()
            return
        self.pay_calisiyor = True
        gizlenen = []
        if self.alarm:
            try:
                for pen in self.alarm.pencereler:
                    x, y = pen.winfo_rootx(), pen.winfo_rooty()
                    if x < k[2] and x + pen.winfo_width() > k[0] and y < k[3] and y + pen.winfo_height() > k[1]:
                        pen.withdraw()
                        gizlenen.append(pen)
                self.root.update()
            except tk.TclError:
                pass
        self.root.after(150 if gizlenen else 1, lambda: self._pay_yakala2(k, gizlenen))

    def _pay_yakala2(self, k, gizlenen):
        try:
            resim = ekran_goruntusu(self.ImageGrab, k)
        except Exception as hata:
            resim = None
            self.pay_sonuc = {"durum": "hata", "mesaj": f"PayPanel ekran görüntüsü alınamadı: {hata}"}
        cekildi_yaz()
        for p in gizlenen:
            try:
                p.deiconify()
                p.lift()
            except tk.TclError:
                pass
        if resim is not None:
            threading.Thread(target=self._pay_oku, args=(resim,), daemon=True).start()

    def _pay_oku(self, resim):
        try:
            on = resim.copy()
            on.thumbnail((248, 118))
            on.save(PAY_ONIZLEME_DOSYASI)
            islem = resim.convert("L")
            islem = islem.resize((islem.width * 2, islem.height * 2))
            try:
                metin = self.pytesseract.image_to_string(islem, lang=OCR_DIL)
            except self.pytesseract.TesseractError:
                metin = self.pytesseract.image_to_string(islem, lang="eng")
            self.pay_sonuc = {"durum": "ok", "metin": metin.strip()}
        except Exception as hata:
            self.pay_sonuc = {"durum": "hata", "mesaj": f"PayPanel okuma hatası: {hata}"}

    def pay_isle(self, sonuc):
        """PayPanel: her talep kartı (ör. "Yatırım | Holigan | Ramo1753" + "O. 25/12 12:37")
        hafızaya alınır ve SADECE yeni bir talep görünce alarm çalar. Sekme değiştirip dönünce
        aynı talepler için tekrar çalmaz. Aynı üye yeniden gelirse açılış saati (O.) farklı
        olduğu için yeni talep sayılır. Görünmeyen talepler bir süre sonra hafızadan silinir."""
        if sonuc["durum"] != "ok":
            pay_durum_yaz(**sonuc)
            return
        metin = sonuc["metin"]
        talepler = pay_talepleri(metin)
        simdi = time.time()
        # hafıza temizliği: saatli talep 6 saat, saatsiz (okunamamış) talep 30 dk görünmezse silinir
        self.pay_hafiza = [h for h in self.pay_hafiza
                           if simdi - h["son"] < (6 * 3600 if h["saat"] else 1800)]
        yeniler = []
        for t in talepler:
            h = pay_hafizada(self.pay_hafiza, t)
            if h:
                h["son"] = simdi
                if t["saat"] and not h["saat"]:
                    h["saat"] = t["saat"]
            else:
                self.pay_hafiza.append({"baslik": t["baslik"], "saat": t["saat"], "son": simdi})
                yeniler.append(t)
        if talepler:
            mesaj = f"PayPanel: {len(talepler)} talep" + (f" — {len(yeniler)} YENİ" if yeniler else " (bilinen)")
        else:
            mesaj = "PayPanel: talep yok"
        pay_durum_yaz(durum="ok", var=bool(yeniler) or (bool(talepler) and self.alarm_pay),
                      metin=metin[:200], mesaj=mesaj)
        if not self.surekli:
            return
        if not talepler:
            if self.alarm_pay:
                self.alarm_pay = False
                if self.alarm and not self.alarm_lc:
                    self.alarm.kapat()
                    self.alarm = None
                    self.son_bildirim = 0
                else:
                    self.alarm_yazisi()
            return
        if not yeniler:
            return                                  # hepsi daha önce görülmüş: sessiz
        self.alarm_pay = True
        if self.alarm:
            self.alarm_yazisi()
        else:
            self.alarm = Alarm(self.root, self.son_sayi, self.alarm_susturuldu, self.alarm_devam)
            self.alarm_yazisi()
        ayar = ayar_yukle()
        konu = str(ayar.get("ntfy", "")).strip()
        if konu and ayar.get("ntfy_aktif", True):
            ozet = ", ".join(t["tur"] for t in yeniler[:3])
            ntfy_arka_plan(konu, "💰 PayPanel: yeni talep",
                           f"{len(yeniler)} yeni talep ({ozet}) – {time.strftime('%H:%M:%S')}")

    def alarm_devam(self, sayi):
        """DEVAM ET: alarm sustu, izleme sürüyor; sohbetler bitip (0) yeni sohbet gelince yine çalar.
        PayPanel: talep yazısı kaybolup yeniden görününce yine çalar."""
        lc, pay = self.alarm_lc, self.alarm_pay
        self.alarm = None
        self.alarm_lc = self.alarm_pay = False
        self.son_bildirim = 0
        if pay:
            self.pay_devam = True
        if not lc:                         # sadece PayPanel için çalmıştı: sohbet takibi etkilenmez
            return
        self.devam_sayi = sayi

        durum_yaz(durum="ok", sayi=sayi, metin="",
                  mesaj=f"My chats ({sayi}) — alarm susturuldu, uyku modu devam ediyor")

    def alarm_susturuldu(self, sayi):
        self.alarm = None
        self.alarm_lc = self.alarm_pay = False
        self.son_bildirim = 0
        if self.surekli:           # SUSTUR = uyku modunu da kapat (AHK susturuldu.txt'yi görür)
            try:
                with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "susturuldu.txt"), "w") as f:
                    f.write(time.strftime("%H:%M:%S"))
            except Exception:
                pass
            self.cik()

    def cik(self, sessiz=False):
        if self.alarm:
            self.alarm.kapat()
        if self.surekli:
            sil(PID_DOSYASI, DUR_DOSYASI, OKU_DOSYASI)
            durum_yaz(durum="durdu", mesaj="İzleme durduruldu")
        else:
            sil(HAZIR_DOSYASI)
        self.root.destroy()


def gereksinim_kontrolu():
    """--kontrol: Uyku modu için gerekenleri denetler, sonucu kontrol.json'a yazar."""
    sonuc = {"python": sys.version.split()[0], "exe": sys.executable}
    try:
        import PIL  # noqa: F401
        sonuc["pillow"] = True
    except Exception:
        sonuc["pillow"] = False
    try:
        import pytesseract  # noqa: F401
        sonuc["pytesseract"] = True
    except Exception:
        sonuc["pytesseract"] = False
    yol = TESSERACT_YOLU if os.path.exists(TESSERACT_YOLU) else (shutil.which("tesseract") or "")
    sonuc["tesseract"] = yol
    diller = []
    if yol:
        try:
            cikti = subprocess.run([yol, "--list-langs"], capture_output=True, text=True, timeout=20,
                                   creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
            diller = [x.strip() for x in (cikti.stdout + cikti.stderr).splitlines()]
        except Exception:
            pass
    sonuc["tur"] = "tur" in diller
    with open(os.path.join(KLASOR, "kontrol.json"), "w", encoding="utf-8") as f:
        json.dump(sonuc, f, ensure_ascii=False)


if __name__ == "__main__":
    if "--kontrol" in sys.argv:
        gereksinim_kontrolu()
        sys.exit(0)
    root = tk.Tk()
    if "--bildirim-test" in sys.argv:
        root.destroy()
        bildirim_testi()
        sys.exit(0)
    if "--arkaplan" in sys.argv or "--oku" in sys.argv:
        root.withdraw()
        ArkaPlan(root, surekli="--arkaplan" in sys.argv)
    elif "--uyuma" in sys.argv:
        sadece_uyuma(root, "--baslat" in sys.argv)
    else:
        Uygulama(root)
    root.mainloop()
