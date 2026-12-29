import { initializeApp } from 'https://www.gstatic.com/firebasejs/11.6.1/firebase-app.js';
import {
  getAuth,
  GoogleAuthProvider,
  onAuthStateChanged,
  signInWithPopup,
  signOut,
} from 'https://www.gstatic.com/firebasejs/11.6.1/firebase-auth.js';
import {
  collection,
  deleteDoc,
  doc,
  getFirestore,
  onSnapshot,
  query,
  setDoc,
  where,
} from 'https://www.gstatic.com/firebasejs/11.6.1/firebase-firestore.js';

import {
  ADZAN_SOUNDS,
  ASMAUL_HUSNA,
  DAILY_DOA,
  DZIKIR_PRESETS,
  FEATURED_SURAHS,
  INDONESIAN_CITIES,
  MAHFUDZOT_QUOTES,
  MAKKAH_LIVE_STREAMS,
  MOODS,
  PRAYERS,
  QURAN_QUOTES,
  SUNNAH_HABITS,
  WALLPAPER_THEMES,
  calculateDistanceToKabahKm,
  calculateQiblaBearing,
  fetchPrayerTimes,
  getLocalDateKey,
  hhmmToMinutes,
} from './quran-data.js';

const makkahBgImg = new Image();
makkahBgImg.crossOrigin = 'anonymous';
makkahBgImg.src = '/makkah-live.jpg';
makkahBgImg.onload = () => {
  if (typeof renderWallpaperCanvas === 'function') renderWallpaperCanvas();
};

const standaloneUrl = new URL(window.location.href);
if (standaloneUrl.hostname === '127.0.0.1') {
  standaloneUrl.hostname = 'localhost';
  window.location.replace(standaloneUrl.toString());
}

const firebaseConfig = await fetch('/firebase-config.json').then((r) => r.json());
const app = initializeApp(firebaseConfig);
const auth = getAuth(app);
const db = getFirestore(app, firebaseConfig.firestoreDatabaseId);

const OperationType = {
  CREATE: 'create',
  UPDATE: 'update',
  DELETE: 'delete',
  LIST: 'list',
  GET: 'get',
  WRITE: 'write',
};

function handleFirestoreError(error, operationType, path) {
  const u = auth.currentUser;
  const errInfo = {
    error: error instanceof Error ? error.message : String(error),
    operationType,
    path,
    authInfo: {
      userId: u?.uid ?? null,
      email: u?.email ?? null,
      emailVerified: u?.emailVerified ?? null,
      isAnonymous: u?.isAnonymous ?? null,
      tenantId: u?.tenantId ?? null,
      providerInfo:
        u?.providerData?.map((p) => ({
          providerId: p.providerId,
          email: p.email,
        })) || [],
    },
  };
  console.error('Firestore Error:', JSON.stringify(errInfo));
  showBanner(`Gagal sinkronisasi: ${errInfo.error}`, true);
  throw new Error(JSON.stringify(errInfo));
}

const state = {
  user: null,
  activeTab: 'beranda',
  darkMode: false,
  city: INDONESIAN_CITIES[0],
  prayerSource: 'Kemenag RI',
  hijriDate: '',
  prayerTimes: {
    imsak: '04:04',
    subuh: '04:14',
    terbit: '05:36',
    dhuha: '06:01',
    dzuhur: '11:54',
    ashar: '15:21',
    maghrib: '18:08',
    isya: '19:24',
    tahajud: '02:30',
  },
  lockScreenEnabled: true,
  alarmEnabled: true,
  reminderMinutesBefore: 10,
  selectedAdzanSound: ADZAN_SOUNDS[0].id,
  alarmEnabledMap: { subuh: true, dzuhur: true, ashar: true, maghrib: true, isya: true },
  snoozeUntilMs: 0,
  forcePreviewLock: false,
  inspTab: 'ayat',
  inspIdx: 0,
  selectedMood: 'semua',
  currentQuoteIndex: new Date().getDate() % QURAN_QUOTES.length,
  selectedSurahNum: 1,
  tilawahSeconds: 0,
  tilawahRunning: false,
  sunnahDone: new Set(),
  wallpaperThemeId: WALLPAPER_THEMES[0].id,
  wallpaperQuoteId: QURAN_QUOTES[0].id,
  wpShowSchedule: true,
  wpShowDate: true,
  wpShowArabic: true,
  tasbihPreset: DZIKIR_PRESETS[0].id,
  tasbihCount: 0,
  tasbihTarget: 33,
  compassHeading: 0,
  zakatMode: 'penghasilan',
  prayerLogs: new Map(),
  favoriteQuotes: new Map(),
  pendingLockPhotoDataUrl: '',
  manualUploadPrayerKey: null,
  notifiedKeys: new Set(),
};

let unsubLogs = null;
let unsubFavs = null;
let unsubSettings = null;
const $ = (id) => document.getElementById(id);

function showBanner(msg, isError = false, openInBrowserLink = false) {
  const el = $('statusBanner');
  el.className = `banner${isError ? ' error' : ''}`;
  el.innerHTML = '';
  const span = document.createElement('span');
  span.textContent = msg;
  el.appendChild(span);
  if (openInBrowserLink) {
    const a = document.createElement('a');
    a.href = standaloneUrl.toString();
    a.target = '_blank';
    a.rel = 'noopener noreferrer';
    a.className = 'btn btn-outline';
    a.textContent = 'Open in Browser to Sign In';
    el.appendChild(a);
  }
  el.classList.remove('hidden');
}

function hideBanner() {
  $('statusBanner').classList.add('hidden');
}

function switchTab(tabName) {
  state.activeTab = tabName;
  document.querySelectorAll('.dock-btn').forEach((b) =>
    b.classList.toggle('active', b.dataset.tab === tabName),
  );
  document.querySelectorAll('.tab-panel').forEach((p) =>
    p.classList.toggle('hidden', p.id !== `tab-${tabName}`),
  );
  if (tabName === 'wallpaper') renderWallpaperCanvas();
}

function playAlarmChime(soundId = state.selectedAdzanSound) {
  try {
    const preset = ADZAN_SOUNDS.find((s) => s.id === soundId) || ADZAN_SOUNDS[0];
    const AudioCtx = window.AudioContext || window.webkitAudioContext;
    if (!AudioCtx) return;
    const ctx = new AudioCtx();
    preset.freqs.forEach((freq, idx) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.value = freq;
      const start = ctx.currentTime + idx * 0.28;
      gain.gain.setValueAtTime(0.001, start);
      gain.gain.exponentialRampToValueAtTime(0.18, start + 0.05);
      gain.gain.exponentialRampToValueAtTime(0.001, start + 0.45);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start(start);
      osc.stop(start + 0.46);
    });
  } catch {
    // Ignore autoplay restriction errors
  }
}

async function ensureSignedIn() {
  if (auth.currentUser) return auth.currentUser;
  if (window.self !== window.top) {
    showBanner(
      'Pratinjau tersemat membatasi popup masuk Google. Buka di tab browser untuk masuk & menyimpan.',
      false,
      true,
    );
  }
  try {
    const res = await signInWithPopup(auth, new GoogleAuthProvider());
    hideBanner();
    return res.user;
  } catch (err) {
    const code = err?.code || '';
    if (
      code === 'auth/popup-blocked' ||
      code === 'auth/popup-closed-by-user' ||
      code === 'auth/cancelled-popup-request' ||
      code === 'auth/unauthorized-domain'
    ) {
      showBanner('Popup masuk Google diblokir atau ditutup. Buka di browser penuh untuk masuk.', true, true);
    } else {
      showBanner(`Gagal masuk dengan Google: ${err?.message || err}`, true);
    }
    return null;
  }
}

async function saveSettingsToCloud() {
  const user = await ensureSignedIn();
  if (!user) return;
  const payload = {
    ownerId: user.uid,
    cityName: state.city.name,
    latitude: state.city.lat,
    longitude: state.city.lng,
    lockScreenEnabled: Boolean(state.lockScreenEnabled),
    reminderMinutesBefore: Number(state.reminderMinutesBefore),
    tasbihCount: Number(state.tasbihCount),
    tasbihTarget: Number(state.tasbihTarget),
    tasbihPreset: String(state.tasbihPreset),
    updatedAt: new Date().toISOString(),
  };
  try {
    await setDoc(doc(db, 'userSettings', user.uid), payload);
  } catch (err) {
    handleFirestoreError(err, OperationType.WRITE, `userSettings/${user.uid}`);
  }
}

async function savePrayerLogToCloud({ prayerKey, status, photoDataUrl, note = '' }) {
  const user = await ensureSignedIn();
  if (!user) return false;
  const dateKey = getLocalDateKey();
  const docId = `${user.uid}_${dateKey}_${prayerKey}`;
  const nowIso = new Date().toISOString();
  const payload = {
    ownerId: user.uid,
    date: dateKey,
    prayerKey,
    status,
    completedAt: nowIso,
    photoDataUrl: photoDataUrl || '',
    note: note.slice(0, 300),
    city: state.city.name,
    updatedAt: nowIso,
  };
  try {
    await setDoc(doc(db, 'prayerLogs', docId), payload);
    state.prayerLogs.set(docId, payload);
    state.forcePreviewLock = false;
    state.pendingLockPhotoDataUrl = '';
    renderAll();
    return true;
  } catch (err) {
    handleFirestoreError(err, OperationType.WRITE, `prayerLogs/${docId}`);
    return false;
  }
}

async function toggleFavoriteQuote(quote) {
  const user = await ensureSignedIn();
  if (!user) return;
  const docId = `${user.uid}_${quote.id}`;
  const exists = state.favoriteQuotes.has(quote.id);
  try {
    if (exists) {
      await deleteDoc(doc(db, 'favoriteQuotes', docId));
      state.favoriteQuotes.delete(quote.id);
    } else {
      const payload = {
        ownerId: user.uid,
        quoteId: quote.id,
        surah: quote.surah,
        ayahNumber: quote.ayahNumber,
        arabic: quote.arabic,
        latin: quote.latin,
        translation: quote.translation,
        mood: quote.mood,
        savedAt: new Date().toISOString(),
      };
      await setDoc(doc(db, 'favoriteQuotes', docId), payload);
      state.favoriteQuotes.set(quote.id, payload);
    }
    renderQuotes();
  } catch (err) {
    handleFirestoreError(err, exists ? OperationType.DELETE : OperationType.WRITE, `favoriteQuotes/${docId}`);
  }
}

function cleanupListeners() {
  unsubLogs?.();
  unsubFavs?.();
  unsubSettings?.();
  unsubLogs = null;
  unsubFavs = null;
  unsubSettings = null;
}

onAuthStateChanged(auth, (user) => {
  cleanupListeners();
  state.user = user;
  if (!user) {
    state.prayerLogs.clear();
    state.favoriteQuotes.clear();
    renderAll();
    return;
  }

  unsubLogs = onSnapshot(
    query(collection(db, 'prayerLogs'), where('ownerId', '==', user.uid)),
    (snap) => {
      state.prayerLogs.clear();
      snap.forEach((d) => state.prayerLogs.set(d.id, d.data()));
      renderAll();
    },
    (err) => handleFirestoreError(err, OperationType.LIST, 'prayerLogs'),
  );

  unsubFavs = onSnapshot(
    query(collection(db, 'favoriteQuotes'), where('ownerId', '==', user.uid)),
    (snap) => {
      state.favoriteQuotes.clear();
      snap.forEach((d) => {
        const data = d.data();
        state.favoriteQuotes.set(data.quoteId, data);
      });
      renderQuotes();
    },
    (err) => handleFirestoreError(err, OperationType.LIST, 'favoriteQuotes'),
  );

  unsubSettings = onSnapshot(
    doc(db, 'userSettings', user.uid),
    (snap) => {
      if (!snap.exists()) return;
      const d = snap.data();
      const found = INDONESIAN_CITIES.find((c) => c.name === d.cityName);
      if (found && found.name !== state.city.name) {
        state.city = found;
        loadPrayerTimes();
      }
      state.lockScreenEnabled = Boolean(d.lockScreenEnabled);
      state.reminderMinutesBefore = Number(d.reminderMinutesBefore ?? 10);
      state.tasbihCount = Number(d.tasbihCount ?? 0);
      state.tasbihTarget = Number(d.tasbihTarget ?? 33);
      state.tasbihPreset = d.tasbihPreset || DZIKIR_PRESETS[0].id;
      renderAll();
    },
    (err) => handleFirestoreError(err, OperationType.GET, `userSettings/${user.uid}`),
  );
  renderAuth();
});

function compressImageFile(file, prayerLabel = '') {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onerror = () => reject(new Error('Gagal membaca gambar'));
    reader.onload = () => {
      const img = new Image();
      img.onerror = () => reject(new Error('Format gambar tidak valid'));
      img.onload = () => {
        const longest = Math.max(img.width, img.height);
        const targetLongest = Math.min(Math.max(longest, 720), 960);
        const scale = targetLongest / Math.max(1, longest);
        const width = Math.max(480, Math.round(img.width * scale));
        const height = Math.max(480, Math.round(img.height * scale));
        const canvas = document.createElement('canvas');
        canvas.width = width;
        canvas.height = height;
        const ctx = canvas.getContext('2d');
        ctx.drawImage(img, 0, 0, width, height);

        // Burn permanent GPS + Real-Time Clock + Prayer Verification Stamp
        const now = new Date();
        const tzOffset = Math.round(-now.getTimezoneOffset() / 60);
        const tzShort = tzOffset === 7 ? 'WIB' : tzOffset === 8 ? 'WITA' : tzOffset === 9 ? 'WIT' : `UTC${tzOffset >= 0 ? '+' : ''}${tzOffset}`;
        const dateStr =
          new Intl.DateTimeFormat('id-ID', {
            weekday: 'short',
            day: '2-digit',
            month: 'short',
            year: 'numeric',
            hour: '2-digit',
            minute: '2-digit',
            second: '2-digit',
            hour12: false,
          }).format(now) + ` ${tzShort}`;
        const { active } = getCurrentAndNextPrayer();
        const pName = prayerLabel || active?.label || 'Sholat';
        const city = state.city?.name || 'Lokasi Perangkat';
        const lat = typeof state.city?.lat === 'number' ? state.city.lat : null;
        const lng = typeof state.city?.lng === 'number' ? state.city.lng : null;
        const locLine = lat !== null && lng !== null
          ? `${city}  •  GPS ${lat.toFixed(4)}, ${lng.toFixed(4)}`
          : city;
        const yy = String(now.getFullYear()).slice(-2);
        const mm = String(now.getMonth() + 1).padStart(2, '0');
        const dd = String(now.getDate()).padStart(2, '0');
        const pCode = pName.slice(0, 2).toUpperCase();
        const hash = Math.abs(
          Array.from(`${now.getTime()}:${pName}:${lat}:${lng}`).reduce(
            (acc, ch) => ((acc << 5) - acc + ch.charCodeAt(0)) | 0,
            5381,
          ),
        )
          .toString(16)
          .toUpperCase()
          .slice(0, 4)
          .padStart(4, '0');
        const verifyId = `ID: SKN-${yy}${mm}${dd}-${pCode}-${hash}`;

        const pad = Math.round(width * 0.032);
        const base = Math.max(14, Math.min(24, Math.round(width * 0.026)));
        const bannerH = Math.round(base * 6.5 + pad * 1.4);
        const bx = pad;
        const by = height - bannerH - pad;
        const bw = width - pad * 2;
        ctx.save();
        ctx.fillStyle = 'rgba(6, 28, 21, 0.84)';
        ctx.strokeStyle = 'rgba(246, 220, 163, 0.72)';
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.roundRect(bx, by, bw, bannerH, 16);
        ctx.fill();
        ctx.stroke();

        const tx = bx + pad * 0.9;
        let ty = by + pad * 0.85 + base;
        ctx.fillStyle = '#F6DCA3';
        ctx.font = `800 ${Math.round(base * 0.95)}px "Plus Jakarta Sans", sans-serif`;
        ctx.fillText(`SAKINAH • BUKTI SHOLAT ${pName.toUpperCase()}`, tx, ty);

        ty += base * 1.55;
        ctx.fillStyle = '#FFFFFF';
        ctx.font = `700 ${base}px "Plus Jakarta Sans", sans-serif`;
        const fullDate = state.hijriDate ? `${dateStr} • ${state.hijriDate}` : dateStr;
        ctx.fillText(fullDate, tx, ty, bw - pad * 1.8);

        ty += base * 1.45;
        ctx.fillStyle = '#D8F3E8';
        ctx.font = `600 ${Math.round(base * 0.9)}px "Plus Jakarta Sans", sans-serif`;
        ctx.fillText(locLine, tx, ty, bw - pad * 1.8);

        ty += base * 1.35;
        ctx.fillStyle = 'rgba(246, 220, 163, 0.85)';
        ctx.font = `600 ${Math.round(base * 0.78)}px "Plus Jakarta Sans", sans-serif`;
        ctx.fillText(`${verifyId}  •  Terverifikasi Perangkat`, tx, ty, bw - pad * 1.8);
        ctx.restore();

        let quality = 0.74;
        let dataUrl = canvas.toDataURL('image/jpeg', quality);
        while (dataUrl.length > 220000 && quality > 0.3) {
          quality -= 0.08;
          dataUrl = canvas.toDataURL('image/jpeg', quality);
        }
        resolve(dataUrl);
      };
      img.src = reader.result;
    };
    reader.readAsDataURL(file);
  });
}

function getTodayLog(prayerKey) {
  const dateKey = getLocalDateKey();
  for (const log of state.prayerLogs.values()) {
    if (log.date === dateKey && log.prayerKey === prayerKey) return log;
  }
  return null;
}

function getCurrentAndNextPrayer() {
  const now = new Date();
  const nowMins = now.getHours() * 60 + now.getMinutes();
  const nowSecs = nowMins * 60 + now.getSeconds();
  let current = null;
  let prevMins = 0;
  let next = null;

  for (const p of PRAYERS) {
    const mins = hhmmToMinutes(state.prayerTimes[p.key]);
    if (nowMins >= mins) {
      current = p;
      prevMins = mins;
    } else if (!next) {
      next = {
        ...p,
        time: state.prayerTimes[p.key],
        diffSecs: mins * 60 - nowSecs,
        spanSecs: Math.max(60, (mins - prevMins) * 60),
      };
    }
  }
  if (!next) {
    const subuhMins = hhmmToMinutes(state.prayerTimes.subuh) + 24 * 60;
    next = {
      ...PRAYERS[0],
      time: state.prayerTimes.subuh,
      diffSecs: subuhMins * 60 - nowSecs,
      spanSecs: Math.max(60, (subuhMins - prevMins) * 60),
    };
  }
  return { current, next };
}

function formatCountdown(secs) {
  const s = Math.max(0, Math.floor(secs));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const r = s % 60;
  return `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}:${String(r).padStart(2, '0')}`;
}

function checkLockScreenAndAlerts() {
  const { current, next } = getCurrentAndNextPrayer();
  $('nextPrayerLabel').textContent = `Menuju Sholat ${next.label} (${next.time})`;
  $('countdownDisplay').textContent = formatCountdown(next.diffSecs);
  const pct = Math.max(4, Math.min(100, Math.round((1 - next.diffSecs / next.spanSecs) * 100)));
  $('heroProgressBar').style.width = `${pct}%`;

  // Pre-adzan & adzan browser alarm check
  if (state.alarmEnabled) {
    const now = new Date();
    const nowMins = now.getHours() * 60 + now.getMinutes();
    const dateKey = getLocalDateKey();

    for (const p of PRAYERS) {
      if (!state.alarmEnabledMap[p.key]) continue;
      const pMins = hhmmToMinutes(state.prayerTimes[p.key]);
      if (state.reminderMinutesBefore > 0 && nowMins === pMins - state.reminderMinutesBefore) {
        const preKey = `pre_${dateKey}_${p.key}`;
        if (!state.notifiedKeys.has(preKey)) {
          state.notifiedKeys.add(preKey);
          playAlarmChime();
          if ('Notification' in window && Notification.permission === 'granted') {
            new Notification(`${state.reminderMinutesBefore} menit lagi waktu ${p.label}`, {
              body: `Bersiap wudhu untuk Sholat ${p.label} pukul ${state.prayerTimes[p.key]}.`,
            });
          }
        }
      }
      if (nowMins === pMins) {
        const exactKey = `exact_${dateKey}_${p.key}`;
        if (!state.notifiedKeys.has(exactKey)) {
          state.notifiedKeys.add(exactKey);
          playAlarmChime();
          if ('Notification' in window && Notification.permission === 'granted') {
            new Notification(`Waktunya Sholat ${p.label} (${state.city.name})`, {
              body: 'Tunaikan sholat dan lampirkan foto bukti sholat untuk membuka layar kunci.',
            });
          }
        }
      }
    }
  }

  const activePrayer = current || PRAYERS[0];
  const activeLog = current ? getTodayLog(current.key) : null;
  const shouldLock =
    state.forcePreviewLock ||
    (state.lockScreenEnabled &&
      Boolean(current) &&
      (!activeLog || activeLog.status === 'pending') &&
      Date.now() > state.snoozeUntilMs);

  const overlay = $('prayerLockOverlay');
  if (shouldLock) {
    $('lockPrayerTitle').textContent = `Waktunya Sholat ${activePrayer.label}`;
    $('lockPrayerSub').textContent = `Waktu ${activePrayer.label} masuk pukul ${state.prayerTimes[activePrayer.key]} (${state.city.name}). Lampirkan foto bukti sholat untuk membuka layar.`;
    const sholatQuotes = QURAN_QUOTES.filter((q) => q.mood === 'sholat');
    const q = sholatQuotes[PRAYERS.findIndex((p) => p.key === activePrayer.key) % sholatQuotes.length];
    $('lockQuoteArabic').textContent = q.arabic;
    $('lockQuoteId').textContent = `"${q.translation}" — QS. ${q.surah}: ${q.ayahNumber}`;
    overlay.dataset.prayerKey = activePrayer.key;
    overlay.classList.remove('hidden');
  } else {
    overlay.classList.add('hidden');
  }
}

function renderAuth() {
  const btn = $('authBtn');
  if (state.user) {
    btn.textContent = `${state.user.displayName || state.user.email} • Keluar`;
    btn.className = 'btn btn-outline';
  } else {
    btn.textContent = 'Sign in with Google';
    btn.className = 'btn btn-primary';
  }
}

function renderBeranda() {
  const { current } = getCurrentAndNextPrayer();
  $('citySelect').value = state.city.name;
  $('heroMeta').textContent = `${state.city.name} • ${state.hijriDate || new Date().toLocaleDateString('id-ID', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' })} • ${state.prayerSource}`;
  $('lockToggle').checked = state.lockScreenEnabled;

  const strip = $('subTimesStrip');
  strip.innerHTML = '';
  [
    `Imsak ${state.prayerTimes.imsak}`,
    `Terbit ${state.prayerTimes.terbit}`,
    `Dhuha ${state.prayerTimes.dhuha}`,
    `Tahajud ${state.prayerTimes.tahajud}`,
  ].forEach((txt) => {
    const sp = document.createElement('span');
    sp.textContent = txt;
    strip.appendChild(sp);
  });

  const list = $('prayerList');
  list.innerHTML = '';
  for (const p of PRAYERS) {
    const log = getTodayLog(p.key);
    const isCurrent = current?.key === p.key;
    const isDone = log && (log.status === 'completed' || log.status === 'udzur');
    const row = document.createElement('div');
    row.className = `prayer-row${isDone ? ' done' : isCurrent ? ' active-now' : ''}`;

    const left = document.createElement('div');
    const titleDiv = document.createElement('div');
    titleDiv.className = 'prayer-name';
    titleDiv.textContent = `${p.label} `;
    const arSpan = document.createElement('span');
    arSpan.className = 'arabic';
    arSpan.style.fontSize = '0.96rem';
    arSpan.style.color = 'var(--muted)';
    arSpan.textContent = p.arabic;
    titleDiv.appendChild(arSpan);

    const subDiv = document.createElement('div');
    subDiv.style.fontSize = '0.76rem';
    subDiv.style.color = 'var(--muted)';
    subDiv.textContent =
      log?.status === 'completed'
        ? 'Tercatat dengan bukti foto'
        : log?.status === 'udzur'
        ? 'Dicatat udzur syar\'i'
        : isCurrent
        ? 'Waktu aktif saat ini'
        : 'Belum ditunaikan';

    left.appendChild(titleDiv);
    left.appendChild(subDiv);

    const right = document.createElement('div');
    right.style.display = 'flex';
    right.style.alignItems = 'center';
    right.style.gap = '9px';

    if (log?.photoDataUrl && /^data:image\/(jpeg|jpg|png|webp);base64,/i.test(log.photoDataUrl)) {
      const img = document.createElement('img');
      img.src = log.photoDataUrl;
      img.alt = `Bukti ${p.label}`;
      img.className = 'proof-thumb';
      right.appendChild(img);
    }

    const timeEl = document.createElement('span');
    timeEl.className = 'prayer-time';
    timeEl.textContent = state.prayerTimes[p.key];
    right.appendChild(timeEl);

    const btn = document.createElement('button');
    btn.className = isDone ? 'btn btn-outline' : 'btn btn-primary';
    btn.style.padding = '6px 11px';
    btn.style.fontSize = '0.76rem';
    btn.textContent = isDone ? 'Ubah' : 'Foto Sholat';
    btn.addEventListener('click', () => openPhotoModal(p.key));
    right.appendChild(btn);

    row.appendChild(left);
    row.appendChild(right);
    list.appendChild(row);
  }

  // Inspirasi Harian (Ayat / Doa / Kata)
  document.querySelectorAll('[data-insp]').forEach((b) =>
    b.classList.toggle('active', b.dataset.insp === state.inspTab),
  );
  if (state.inspTab === 'ayat') {
    const q = QURAN_QUOTES[(new Date().getDate() + state.inspIdx) % QURAN_QUOTES.length];
    $('homeInspArabic').textContent = q.arabic;
    $('homeInspLatin').textContent = q.latin;
    $('homeInspId').textContent = `"${q.translation}"`;
    $('homeInspRef').textContent = `QS. ${q.surah}: ${q.ayahNumber}`;
  } else if (state.inspTab === 'doa') {
    const d = DAILY_DOA[state.inspIdx % DAILY_DOA.length];
    $('homeInspArabic').textContent = d.arabic;
    $('homeInspLatin').textContent = d.latin;
    $('homeInspId').textContent = `"${d.translation}"`;
    $('homeInspRef').textContent = `${d.title} • ${d.category}`;
  } else {
    const m = MAHFUDZOT_QUOTES[state.inspIdx % MAHFUDZOT_QUOTES.length];
    $('homeInspArabic').textContent = m.arabic;
    $('homeInspLatin').textContent = m.latin;
    $('homeInspId').textContent = `"${m.translation}"`;
    $('homeInspRef').textContent = m.author;
  }
}

function renderWallpaperControls() {
  const chips = $('wallpaperThemeChips');
  chips.innerHTML = '';
  for (const t of WALLPAPER_THEMES) {
    const btn = document.createElement('button');
    btn.className = `chip${state.wallpaperThemeId === t.id ? ' active' : ''}`;
    btn.textContent = t.name;
    btn.addEventListener('click', () => {
      state.wallpaperThemeId = t.id;
      renderWallpaperControls();
      renderWallpaperCanvas();
    });
    chips.appendChild(btn);
  }

  const sel = $('wallpaperQuoteSelect');
  if (sel.options.length === 0) {
    for (const q of QURAN_QUOTES) {
      const opt = document.createElement('option');
      opt.value = q.id;
      opt.textContent = `QS. ${q.surah}: ${q.ayahNumber} (${q.mood})`;
      sel.appendChild(opt);
    }
  }
  sel.value = state.wallpaperQuoteId;
  $('wpShowSchedule').checked = state.wpShowSchedule;
  $('wpShowDate').checked = state.wpShowDate;
  $('wpShowArabic').checked = state.wpShowArabic;
}

function wrapCanvasText(ctx, text, x, y, maxWidth, lineHeight, maxLines = 8) {
  const words = text.split(' ');
  let line = '';
  let cy = y;
  let count = 0;
  for (const w of words) {
    const test = line ? `${line} ${w}` : w;
    if (ctx.measureText(test).width > maxWidth && line) {
      ctx.fillText(line, x, cy);
      line = w;
      cy += lineHeight;
      count += 1;
      if (count >= maxLines - 1) break;
    } else {
      line = test;
    }
  }
  if (line) ctx.fillText(line, x, cy);
  return cy + lineHeight;
}

function renderWallpaperCanvas() {
  const canvas = $('wallpaperCanvas');
  if (!canvas) return;
  const ctx = canvas.getContext('2d');
  const W = canvas.width;
  const H = canvas.height;
  const theme = WALLPAPER_THEMES.find((t) => t.id === state.wallpaperThemeId) || WALLPAPER_THEMES[0];
  const quote = QURAN_QUOTES.find((q) => q.id === state.wallpaperQuoteId) || QURAN_QUOTES[0];

  const hasPhoto = Boolean(theme.bgImage && makkahBgImg.complete && makkahBgImg.naturalWidth > 0);
  if (hasPhoto) {
    // Draw 9:16 Masjidil Haram Ka'bah cover-fit
    const imgRatio = makkahBgImg.naturalWidth / makkahBgImg.naturalHeight;
    const canvasRatio = W / H;
    let dw = W;
    let dh = H;
    let dx = 0;
    let dy = 0;
    if (imgRatio > canvasRatio) {
      dh = H;
      dw = H * imgRatio;
      dx = (W - dw) / 2;
    } else {
      dw = W;
      dh = W / imgRatio;
      dy = (H - dh) / 2;
    }
    ctx.drawImage(makkahBgImg, dx, dy, dw, dh);

    // Cinematic starry sky top gradient & bottom schedule vignette leaving Ka'bah clear
    const scrim = ctx.createLinearGradient(0, 0, 0, H);
    scrim.addColorStop(0, 'rgba(4, 15, 22, 0.72)');
    scrim.addColorStop(0.38, 'rgba(4, 15, 22, 0.34)');
    scrim.addColorStop(0.66, 'rgba(4, 15, 22, 0.08)');
    scrim.addColorStop(1, 'rgba(4, 15, 22, 0.84)');
    ctx.fillStyle = scrim;
    ctx.fillRect(0, 0, W, H);
  } else {
    const grad = ctx.createLinearGradient(0, 0, 0, H);
    grad.addColorStop(0, theme.bgTop);
    grad.addColorStop(1, theme.bgBottom);
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, W, H);
  }

  // Subtle gold frame
  ctx.strokeStyle = theme.accent;
  ctx.globalAlpha = 0.28;
  ctx.lineWidth = 4;
  ctx.beginPath();
  ctx.roundRect(56, 56, W - 112, H - 112, 64);
  ctx.stroke();
  ctx.globalAlpha = 1;

  ctx.textAlign = 'center';
  if (state.wpShowDate) {
    ctx.fillStyle = theme.accent;
    ctx.font = 'bold 34px "Plus Jakarta Sans", sans-serif';
    ctx.fillText(
      hasPhoto
        ? `🕋 LIVE MAKKAH • ${state.city.name.toUpperCase()}`
        : `☪ SAKINAH • ${state.city.name.toUpperCase()}`,
      W / 2,
      hasPhoto ? 245 : 460,
    );
    ctx.fillStyle = theme.subtext;
    ctx.font = '600 28px "Plus Jakarta Sans", sans-serif';
    ctx.fillText(
      state.hijriDate || new Date().toLocaleDateString('id-ID', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }),
      W / 2,
      hasPhoto ? 295 : 512,
    );
  }

  // Quote panel (placed cleanly in upper night sky on Live Makkah so Ka'bah shines below!)
  const qTop = hasPhoto ? 345 : 620;
  const qHeight = hasPhoto ? 660 : 860;
  ctx.fillStyle = theme.cardBg;
  ctx.beginPath();
  ctx.roundRect(84, qTop, W - 168, qHeight, 44);
  ctx.fill();

  let cursorY = qTop + 120;
  if (state.wpShowArabic) {
    ctx.fillStyle = theme.text;
    ctx.font = hasPhoto ? '56px "Amiri", serif' : '62px "Amiri", serif';
    cursorY = wrapCanvasText(ctx, quote.arabic, W / 2, cursorY, W - 250, hasPhoto ? 92 : 102, 3) + 28;
  }

  ctx.fillStyle = theme.subtext;
  ctx.font = hasPhoto ? '600 32px "Plus Jakarta Sans", sans-serif' : '600 36px "Plus Jakarta Sans", sans-serif';
  cursorY = wrapCanvasText(ctx, `"${quote.translation}"`, W / 2, cursorY, W - 260, hasPhoto ? 48 : 56, 4) + 22;

  ctx.fillStyle = theme.accent;
  ctx.font = '800 32px "Plus Jakarta Sans", sans-serif';
  ctx.fillText(`— QS. ${quote.surah}: ${quote.ayahNumber} —`, W / 2, Math.min(cursorY, qTop + qHeight - 48));

  // Prayer Schedule Strip at bottom
  if (state.wpShowSchedule) {
    const sTop = hasPhoto ? 1825 : 1580;
    const sHeight = hasPhoto ? 390 : 450;
    ctx.fillStyle = hasPhoto ? 'rgba(4, 15, 22, 0.74)' : theme.cardBg;
    ctx.beginPath();
    ctx.roundRect(84, sTop, W - 168, sHeight, 40);
    ctx.fill();

    ctx.fillStyle = theme.accent;
    ctx.font = '800 28px "Plus Jakarta Sans", sans-serif';
    ctx.fillText('JADWAL SHOLAT HARI INI', W / 2, sTop + 72);

    const colW = (W - 220) / 5;
    PRAYERS.forEach((p, i) => {
      const cx = 110 + colW * i + colW / 2;
      ctx.fillStyle = theme.subtext;
      ctx.font = '700 26px "Plus Jakarta Sans", sans-serif';
      ctx.fillText(p.label, cx, sTop + 165);

      ctx.fillStyle = theme.text;
      ctx.font = '800 38px "Plus Jakarta Sans", sans-serif';
      ctx.fillText(state.prayerTimes[p.key], cx, sTop + 235);
    });

    ctx.fillStyle = theme.subtext;
    ctx.font = '600 24px "Plus Jakarta Sans", sans-serif';
    ctx.fillText(
      `Imsak ${state.prayerTimes.imsak}  •  Terbit ${state.prayerTimes.terbit}  •  Dhuha ${state.prayerTimes.dhuha}`,
      W / 2,
      sTop + sHeight - 48,
    );
  }
}

function renderAlarmTab() {
  $('alarmMasterToggle').checked = state.alarmEnabled;

  const preChips = $('preAdzanChips');
  preChips.innerHTML = '';
  [0, 5, 10, 15, 20, 30].forEach((mins) => {
    const btn = document.createElement('button');
    btn.className = `chip${state.reminderMinutesBefore === mins ? ' active' : ''}`;
    btn.textContent = mins === 0 ? 'Tepat Waktu' : `${mins} menit sebelum`;
    btn.addEventListener('click', () => {
      state.reminderMinutesBefore = mins;
      renderAlarmTab();
    });
    preChips.appendChild(btn);
  });

  const sel = $('adzanSoundSelect');
  if (sel.options.length === 0) {
    for (const s of ADZAN_SOUNDS) {
      const opt = document.createElement('option');
      opt.value = s.id;
      opt.textContent = s.label;
      sel.appendChild(opt);
    }
  }
  sel.value = state.selectedAdzanSound;

  const list = $('alarmPrayerToggles');
  list.innerHTML = '';
  for (const p of PRAYERS) {
    const label = document.createElement('label');
    label.className = 'prayer-row';
    label.style.cursor = 'pointer';

    const left = document.createElement('div');
    const nm = document.createElement('div');
    nm.className = 'prayer-name';
    nm.textContent = `Alarm Sholat ${p.label}`;
    const tm = document.createElement('div');
    tm.style.fontSize = '0.8rem';
    tm.style.color = 'var(--muted)';
    tm.textContent = `Pukul ${state.prayerTimes[p.key]} (${state.city.name})`;
    left.appendChild(nm);
    left.appendChild(tm);

    const cb = document.createElement('input');
    cb.type = 'checkbox';
    cb.checked = Boolean(state.alarmEnabledMap[p.key]);
    cb.addEventListener('change', () => {
      state.alarmEnabledMap[p.key] = cb.checked;
    });

    label.appendChild(left);
    label.appendChild(cb);
    list.appendChild(label);
  }
}

function getFilteredQuotes() {
  if (state.selectedMood === 'semua') return QURAN_QUOTES;
  return QURAN_QUOTES.filter((q) => q.mood === state.selectedMood);
}

function renderQuotes() {
  const chipsEl = $('moodChips');
  chipsEl.innerHTML = '';
  for (const m of MOODS) {
    const btn = document.createElement('button');
    btn.className = `chip${state.selectedMood === m.key ? ' active' : ''}`;
    btn.textContent = m.label;
    btn.addEventListener('click', () => {
      state.selectedMood = m.key;
      state.currentQuoteIndex = 0;
      renderQuotes();
    });
    chipsEl.appendChild(btn);
  }

  const pool = getFilteredQuotes();
  const quote = pool[state.currentQuoteIndex % pool.length] || QURAN_QUOTES[0];
  $('quoteArabic').textContent = quote.arabic;
  $('quoteLatin').textContent = quote.latin;
  $('quoteTranslation').textContent = `"${quote.translation}"`;
  $('quoteRef').textContent = `QS. ${quote.surah}: ${quote.ayahNumber}`;
  $('favQuoteBtn').textContent = state.favoriteQuotes.has(quote.id) ? '★ Tersimpan' : '☆ Favorit';

  const favList = $('favoritesList');
  favList.innerHTML = '';
  if (state.favoriteQuotes.size === 0) {
    const p = document.createElement('p');
    p.style.color = 'var(--muted)';
    p.style.fontSize = '0.85rem';
    p.style.margin = '0';
    p.textContent = state.user
      ? 'Belum ada ayat favorit.'
      : 'Masuk dengan Google saat menyimpan ayat favorit agar tersinkron di semua perangkat.';
    favList.appendChild(p);
  } else {
    for (const fq of state.favoriteQuotes.values()) {
      const item = document.createElement('div');
      item.className = 'prayer-row';
      item.style.flexDirection = 'column';
      item.style.alignItems = 'stretch';

      const ar = document.createElement('div');
      ar.className = 'arabic';
      ar.style.fontSize = '1.25rem';
      ar.style.textAlign = 'right';
      ar.textContent = fq.arabic;

      const tr = document.createElement('div');
      tr.style.fontSize = '0.86rem';
      tr.textContent = `"${fq.translation}"`;

      const foot = document.createElement('div');
      foot.style.display = 'flex';
      foot.style.justifyContent = 'space-between';
      foot.style.alignItems = 'center';
      foot.style.marginTop = '6px';

      const ref = document.createElement('span');
      ref.className = 'quote-ref';
      ref.textContent = `QS. ${fq.surah}: ${fq.ayahNumber}`;

      const del = document.createElement('button');
      del.className = 'btn btn-danger';
      del.style.padding = '5px 10px';
      del.style.fontSize = '0.75rem';
      del.textContent = 'Hapus';
      del.addEventListener('click', () => toggleFavoriteQuote({ ...fq, id: fq.quoteId }));

      foot.appendChild(ref);
      foot.appendChild(del);
      item.appendChild(ar);
      item.appendChild(tr);
      item.appendChild(foot);
      favList.appendChild(item);
    }
  }

  // Ramadhan 30-Juz Khatam Tracker + Full 114-Surah Reader
  renderKhatamRamadhan();

  // Quick featured surah chips
  const sChips = $('surahChips');
  sChips.innerHTML = '';
  for (const s of FEATURED_SURAHS) {
    const b = document.createElement('button');
    b.className = `chip${state.selectedSurahNum === s.number ? ' active' : ''}`;
    b.textContent = `${s.number}. ${s.name}`;
    b.addEventListener('click', () => {
      loadWebSurah(s.number);
    });
    sChips.appendChild(b);
  }
  const fullSel = $('fullSurahSelect');
  if (fullSel && fullSel.options.length === 0) {
    initWebFullSurahList();
  } else if (fullSel) {
    fullSel.value = String(state.selectedSurahNum);
  }
  renderActiveWebSurahAyahs();
}

const KHATAM_JUZ_START_SURAHS = [
  1, 2, 2, 3, 4, 4, 5, 6, 7, 8,
  9, 11, 12, 15, 17, 18, 21, 23, 25, 27,
  29, 33, 36, 39, 41, 46, 51, 58, 67, 78,
];
const webSurahCache = new Map();
let webKhatamSlots = new Set(
  (() => {
    try {
      return JSON.parse(localStorage.getItem('sakinah_web_khatam_slots') || '[]');
    } catch {
      return [];
    }
  })(),
);

function saveWebKhatam() {
  try {
    localStorage.setItem('sakinah_web_khatam_slots', JSON.stringify(Array.from(webKhatamSlots)));
  } catch {}
}

function getCurrentKhatamJuzWeb() {
  for (let j = 1; j <= 30; j++) {
    const done = PRAYERS.every((p) => webKhatamSlots.has(`j${j}_${p.key}`));
    if (!done) return j;
  }
  return 30;
}

function renderKhatamRamadhan() {
  const summaryEl = $('khatamSummaryText');
  if (!summaryEl) return;
  let completedJuz = 0;
  for (let j = 1; j <= 30; j++) {
    if (PRAYERS.every((p) => webKhatamSlots.has(`j${j}_${p.key}`))) completedJuz++;
  }
  const totalSlots = webKhatamSlots.size;
  const pct = Math.round((totalSlots / 150) * 100);
  const pages = totalSlots * 4;
  const activeJuz = getCurrentKhatamJuzWeb();

  summaryEl.textContent = `${completedJuz} / 30 Juz selesai (±${pages}/600 halaman) • Target Hari Ini: Juz ${activeJuz} (4 halaman tiap selesai sholat fardhu).`;
  $('khatamPctBadge').textContent = `${pct}%`;
  $('khatamProgressBar').style.width = `${pct}%`;
  const readActiveBtn = $('khatamReadActiveBtn');
  readActiveBtn.textContent = `📖 Baca Juz ${activeJuz}`;
  readActiveBtn.onclick = () => loadWebSurah(KHATAM_JUZ_START_SURAHS[activeJuz - 1] || 1);

  $('khatamResetBtn').onclick = () => {
    webKhatamSlots.clear();
    saveWebKhatam();
    renderKhatamRamadhan();
    showBanner('Progres Khatam 30 Juz direset ke Juz 1.');
  };

  const markBtn = $('khatamMarkSessionBtn');
  if (markBtn) {
    markBtn.onclick = () => {
      const juz = getCurrentKhatamJuzWeb();
      for (const p of PRAYERS) {
        const key = `j${juz}_${p.key}`;
        if (!webKhatamSlots.has(key)) {
          webKhatamSlots.add(key);
          saveWebKhatam();
          renderKhatamRamadhan();
          showBanner(`Alhamdulillah! Sesi ${p.label} Juz ${juz} tercatat.`);
          return;
        }
      }
      showBanner('MasyaAllah! Semua 30 Juz Ramadhan sudah khatam!');
    };
  }

  const todayRow = $('khatamTodayRow');
  todayRow.innerHTML = '';
  const lbl = document.createElement('span');
  lbl.style.fontSize = '0.82rem';
  lbl.style.fontWeight = '700';
  lbl.textContent = `Sesi Juz ${activeJuz}:`;
  todayRow.appendChild(lbl);
  for (const p of PRAYERS) {
    const key = `j${activeJuz}_${p.key}`;
    const done = webKhatamSlots.has(key);
    const chip = document.createElement('button');
    chip.type = 'button';
    chip.className = `chip${done ? ' active' : ''}`;
    chip.textContent = `${done ? '✓ ' : ''}${p.label}`;
    chip.addEventListener('click', () => {
      if (webKhatamSlots.has(key)) webKhatamSlots.delete(key);
      else webKhatamSlots.add(key);
      saveWebKhatam();
      renderKhatamRamadhan();
    });
    todayRow.appendChild(chip);
  }

  const grid = $('khatamJuzGrid');
  grid.innerHTML = '';
  for (let j = 1; j <= 30; j++) {
    const slots = PRAYERS.filter((p) => webKhatamSlots.has(`j${j}_${p.key}`)).length;
    const isDone = slots === 5;
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = `chip${isDone ? ' active' : ''}`;
    btn.style.width = '100%';
    btn.style.textAlign = 'center';
    btn.style.padding = '7px 6px';
    btn.textContent = isDone ? `✓ Juz ${j}` : `Juz ${j} (${slots}/5)`;
    btn.title = `Klik untuk tandai selesai / buka Juz ${j}`;
    btn.addEventListener('click', () => {
      for (const p of PRAYERS) {
        const k = `j${j}_${p.key}`;
        if (isDone) webKhatamSlots.delete(k);
        else webKhatamSlots.add(k);
      }
      saveWebKhatam();
      renderKhatamRamadhan();
    });
    grid.appendChild(btn);
  }
}

async function initWebFullSurahList() {
  const fullSel = $('fullSurahSelect');
  if (!fullSel) return;
  fullSel.innerHTML = '';
  for (let i = 1; i <= 114; i++) {
    const opt = document.createElement('option');
    opt.value = String(i);
    const feat = FEATURED_SURAHS.find((s) => s.number === i);
    opt.textContent = feat ? `${i}. ${feat.name}` : `Surah ke-${i}`;
    fullSel.appendChild(opt);
  }
  fullSel.value = String(state.selectedSurahNum);
  fullSel.onchange = () => loadWebSurah(Number(fullSel.value));

  try {
    const res = await fetch('https://equran.id/api/v2/surat').then((r) => r.json());
    if (Array.isArray(res?.data) && res.data.length === 114) {
      fullSel.innerHTML = '';
      for (const s of res.data) {
        const opt = document.createElement('option');
        opt.value = String(s.nomor);
        opt.textContent = `${s.nomor}. ${s.namaLatin} (${s.jumlahAyat} ayat)`;
        fullSel.appendChild(opt);
      }
      fullSel.value = String(state.selectedSurahNum);
    }
  } catch {}
}

async function loadWebSurah(num) {
  state.selectedSurahNum = num;
  const fullSel = $('fullSurahSelect');
  if (fullSel) fullSel.value = String(num);
  const sList = $('surahReaderList');
  if (!webSurahCache.has(num)) {
    const localFeat = FEATURED_SURAHS.find((s) => s.number === num);
    if (sList) {
      sList.innerHTML = '<div style="padding:14px;color:var(--muted);">Memuat teks surah...</div>';
    }
    try {
      const res = await fetch(`https://equran.id/api/v2/surat/${num}`).then((r) => r.json());
      if (Array.isArray(res?.data?.ayat) && res.data.ayat.length > 0) {
        webSurahCache.set(
          num,
          res.data.ayat.map((a) => ({
            n: a.nomorAyat,
            ar: a.teksArab,
            latin: a.teksLatin || '',
            id: a.teksIndonesia || '',
          })),
        );
      } else if (localFeat) {
        webSurahCache.set(num, localFeat.ayahs);
      }
    } catch {
      if (localFeat) webSurahCache.set(num, localFeat.ayahs);
    }
  }
  renderQuotes();
}

function renderActiveWebSurahAyahs() {
  const sList = $('surahReaderList');
  if (!sList) return;
  const localFeat = FEATURED_SURAHS.find((s) => s.number === state.selectedSurahNum);
  const ayahs = webSurahCache.get(state.selectedSurahNum) || localFeat?.ayahs || [];
  sList.innerHTML = '';
  if (ayahs.length === 0) {
    loadWebSurah(state.selectedSurahNum);
    return;
  }
  for (const ay of ayahs) {
    const row = document.createElement('div');
    row.className = 'prayer-row';
    row.style.flexDirection = 'column';
    row.style.alignItems = 'stretch';

    const ar = document.createElement('div');
    ar.className = 'arabic';
    ar.style.fontSize = '1.45rem';
    ar.style.textAlign = 'right';
    ar.style.color = 'var(--emerald-deep)';
    ar.textContent = `${ay.ar} ﴿${ay.n}﴾`;
    row.appendChild(ar);

    if (ay.latin) {
      const lt = document.createElement('div');
      lt.style.fontSize = '0.8rem';
      lt.style.fontStyle = 'italic';
      lt.style.color = 'var(--gold)';
      lt.textContent = ay.latin;
      row.appendChild(lt);
    }

    const tr = document.createElement('div');
    tr.style.fontSize = '0.86rem';
    tr.style.color = 'var(--muted)';
    tr.textContent = `${ay.n}. ${ay.id}`;
    row.appendChild(tr);
    sList.appendChild(row);
  }
}

function renderIbadah() {
  const todayKey = getLocalDateKey();
  let todayDone = 0;
  let totalWithPhoto = 0;
  const byDate = new Map();

  for (const log of state.prayerLogs.values()) {
    if (log.status === 'completed' || log.status === 'udzur') {
      byDate.set(log.date, (byDate.get(log.date) || 0) + 1);
      if (log.date === todayKey) todayDone += 1;
    }
    if (log.status === 'completed' && log.photoDataUrl) totalWithPhoto += 1;
  }

  let streak = 0;
  const cursor = new Date();
  for (let i = 0; i < 365; i += 1) {
    const key = getLocalDateKey(cursor);
    if ((byDate.get(key) || 0) >= 5) {
      streak += 1;
      cursor.setDate(cursor.getDate() - 1);
    } else if (i === 0) {
      cursor.setDate(cursor.getDate() - 1);
    } else {
      break;
    }
  }

  $('statToday').textContent = `${todayDone}/5`;
  $('statStreak').textContent = `${streak} hr`;
  $('statPhotos').textContent = String(totalWithPhoto);

  const bars = $('weekBars');
  bars.innerHTML = '';
  const dayNames = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
  for (let offset = 6; offset >= 0; offset -= 1) {
    const dt = new Date();
    dt.setDate(dt.getDate() - offset);
    const cnt = Math.min(5, byDate.get(getLocalDateKey(dt)) || 0);
    const col = document.createElement('div');
    col.className = 'bar-col';

    const cEl = document.createElement('div');
    cEl.style.fontSize = '0.72rem';
    cEl.style.fontWeight = '700';
    cEl.textContent = String(cnt);

    const fill = document.createElement('div');
    fill.className = 'bar-fill';
    fill.style.height = `${Math.max(8, (cnt / 5) * 76)}px`;

    const lEl = document.createElement('div');
    lEl.style.fontSize = '0.72rem';
    lEl.style.color = 'var(--muted)';
    lEl.textContent = dayNames[dt.getDay()];

    col.appendChild(cEl);
    col.appendChild(fill);
    col.appendChild(lEl);
    bars.appendChild(col);
  }

  const gallery = $('photoGallery');
  gallery.innerHTML = '';
  const photoLogs = [...state.prayerLogs.values()]
    .filter((l) => l.photoDataUrl && /^data:image\/(jpeg|jpg|png|webp);base64,/i.test(l.photoDataUrl))
    .sort((a, b) => (b.completedAt || '').localeCompare(a.completedAt || ''))
    .slice(0, 8);
  if (photoLogs.length === 0) {
    const emp = document.createElement('p');
    emp.style.color = 'var(--muted)';
    emp.style.fontSize = '0.84rem';
    emp.style.margin = '0';
    emp.textContent = 'Belum ada foto bukti sholat.';
    gallery.appendChild(emp);
  } else {
    for (const pl of photoLogs) {
      const fig = document.createElement('div');
      fig.style.textAlign = 'center';
      const img = document.createElement('img');
      img.src = pl.photoDataUrl;
      img.alt = pl.prayerKey;
      img.style.width = '100%';
      img.style.aspectRatio = '1';
      img.style.objectFit = 'cover';
      img.style.borderRadius = '10px';
      const cap = document.createElement('div');
      cap.style.fontSize = '0.72rem';
      cap.style.fontWeight = '700';
      cap.textContent = `${pl.prayerKey} • ${pl.date.slice(5)}`;
      fig.appendChild(img);
      fig.appendChild(cap);
      gallery.appendChild(fig);
    }
  }

  // Sunnah Habits checklist
  const sunnahList = $('sunnahList');
  sunnahList.innerHTML = '';
  for (const h of SUNNAH_HABITS) {
    const done = state.sunnahDone.has(h.id);
    const label = document.createElement('label');
    label.className = `prayer-row${done ? ' done' : ''}`;
    label.style.cursor = 'pointer';

    const left = document.createElement('div');
    const nm = document.createElement('div');
    nm.className = 'prayer-name';
    nm.textContent = h.label;
    const ds = document.createElement('div');
    ds.style.fontSize = '0.78rem';
    ds.style.color = 'var(--muted)';
    ds.textContent = h.desc;
    left.appendChild(nm);
    left.appendChild(ds);

    const cb = document.createElement('input');
    cb.type = 'checkbox';
    cb.checked = done;
    cb.addEventListener('change', () => {
      if (cb.checked) state.sunnahDone.add(h.id);
      else state.sunnahDone.delete(h.id);
      renderIbadah();
    });

    label.appendChild(left);
    label.appendChild(cb);
    sunnahList.appendChild(label);
  }
}

function renderDoaAndAsma() {
  const doaList = $('doaList');
  if (doaList.children.length === 0) {
    for (const d of DAILY_DOA) {
      const row = document.createElement('div');
      row.className = 'prayer-row';
      row.style.flexDirection = 'column';
      row.style.alignItems = 'stretch';

      const head = document.createElement('div');
      head.style.display = 'flex';
      head.style.justifyContent = 'space-between';
      head.style.fontWeight = '800';
      head.style.fontSize = '0.9rem';
      head.textContent = `${d.title} (${d.category})`;

      const ar = document.createElement('div');
      ar.className = 'arabic';
      ar.style.fontSize = '1.35rem';
      ar.style.textAlign = 'right';
      ar.style.color = 'var(--emerald-deep)';
      ar.textContent = d.arabic;

      const lt = document.createElement('div');
      lt.style.fontSize = '0.8rem';
      lt.style.fontStyle = 'italic';
      lt.style.color = 'var(--muted)';
      lt.textContent = d.latin;

      const tr = document.createElement('div');
      tr.style.fontSize = '0.86rem';
      tr.textContent = d.translation;

      row.appendChild(head);
      row.appendChild(ar);
      row.appendChild(lt);
      row.appendChild(tr);
      doaList.appendChild(row);
    }
  }

  const asmaGrid = $('asmaGrid');
  if (asmaGrid.children.length === 0) {
    for (const a of ASMAUL_HUSNA) {
      const c = document.createElement('div');
      c.className = 'asma-card';
      const ar = document.createElement('div');
      ar.className = 'arabic';
      ar.style.fontSize = '1.4rem';
      ar.style.color = 'var(--emerald-deep)';
      ar.textContent = a.arabic;
      const lt = document.createElement('div');
      lt.style.fontWeight = '800';
      lt.style.fontSize = '0.86rem';
      lt.textContent = `${a.num}. ${a.latin}`;
      const mn = document.createElement('div');
      mn.style.fontSize = '0.76rem';
      mn.style.color = 'var(--muted)';
      mn.textContent = a.meaning;
      c.appendChild(ar);
      c.appendChild(lt);
      c.appendChild(mn);
      asmaGrid.appendChild(c);
    }
  }
}

function renderKiblatTasbihZakat() {
  const bearing = calculateQiblaBearing(state.city.lat, state.city.lng);
  const distKm = calculateDistanceToKabahKm(state.city.lat, state.city.lng);
  $('qiblaDegree').textContent = `${bearing.toFixed(1)}° Barat Laut • ${distKm.toLocaleString('id-ID')} km ke Ka'bah (${state.city.name})`;
  $('compassArrow').style.transform = `rotate(${(bearing - state.compassHeading + 360) % 360}deg)`;

  const preset = DZIKIR_PRESETS.find((d) => d.id === state.tasbihPreset) || DZIKIR_PRESETS[0];
  $('tasbihArabic').textContent = preset.arabic;
  $('tasbihMeaning').textContent = `${preset.label} — ${preset.meaning}`;
  $('tasbihCountBtn').textContent = String(state.tasbihCount);
  $('tasbihProgress').textContent = `Target: ${state.tasbihCount % state.tasbihTarget} / ${state.tasbihTarget} (Putaran ke-${Math.floor(state.tasbihCount / state.tasbihTarget) + 1})`;

  const sel = $('tasbihPresetSelect');
  if (sel.options.length === 0) {
    for (const p of DZIKIR_PRESETS) {
      const opt = document.createElement('option');
      opt.value = p.id;
      opt.textContent = `${p.label} (${p.target}x)`;
      sel.appendChild(opt);
    }
  }
  sel.value = preset.id;

  // Zakat calculation
  const income = Math.max(0, Number($('zakatIncomeInput').value || 0));
  const bonus = Math.max(0, Number($('zakatBonusInput').value || 0));
  const debt = Math.max(0, Number($('zakatDebtInput').value || 0));
  const net = Math.max(0, income + bonus - debt);
  const nisab = state.zakatMode === 'penghasilan' ? 10625000 : 127500000;
  const wajib = net >= nisab;
  const zakat = wajib ? Math.round(net * 0.025) : 0;
  $('zakatResultAmount').textContent = `Rp ${zakat.toLocaleString('id-ID')}`;
  $('zakatStatusText').textContent = wajib
    ? 'Mencapai Nisab • Wajib Zakat (2,5%)'
    : `Belum mencapai nisab (Rp ${nisab.toLocaleString('id-ID')})`;
}

function renderAll() {
  renderAuth();
  renderBeranda();
  renderWallpaperControls();
  renderWallpaperCanvas();
  renderAlarmTab();
  renderQuotes();
  renderIbadah();
  renderDoaAndAsma();
  renderKiblatTasbihZakat();
  checkLockScreenAndAlerts();
}

function openPhotoModal(prayerKey) {
  state.manualUploadPrayerKey = prayerKey;
  const p = PRAYERS.find((x) => x.key === prayerKey);
  $('modalPrayerTitle').textContent = `Bukti Foto Sholat ${p?.label || ''}`;
  $('modalPhotoPreview').classList.add('hidden');
  $('modalPhotoPreview').src = '';
  $('modalNoteInput').value = '';
  $('modalPhotoInput').value = '';
  $('photoModal').classList.remove('hidden');
}

async function loadPrayerTimes() {
  const res = await fetchPrayerTimes(new Date(), state.city);
  state.prayerTimes = res.times;
  state.prayerSource = res.source;
  state.hijriDate = res.hijri;
  renderAll();
}

let customDetectedCity = null;

function ensureCityOption(cityObj) {
  const citySel = $('citySelect');
  if (!citySel || !cityObj?.name) return;
  const exists = Array.from(citySel.options).some((o) => o.value === cityObj.name);
  if (!exists) {
    const opt = document.createElement('option');
    opt.value = cityObj.name;
    opt.textContent = `📍 ${cityObj.name}`;
    citySel.insertBefore(opt, citySel.firstChild);
  }
  citySel.value = cityObj.name;
}

async function detectUserLocationWeb({ useGps = false, silent = false } = {}) {
  const tzFallback = Math.round(-new Date().getTimezoneOffset() / 60);
  const applyDetected = async (lat, lng, rawName, tz, label) => {
    const name =
      (rawName || '')
        .replace(/^(Kota|City of)\s+/i, '')
        .trim() || `Lokasi Anda (${lat.toFixed(2)}, ${lng.toFixed(2)})`;
    customDetectedCity = { name, lat, lng, tz: Number.isFinite(tz) ? tz : tzFallback };
    state.city = customDetectedCity;
    ensureCityOption(customDetectedCity);
    await loadPrayerTimes();
    if (!silent) showBanner(`Lokasi terdeteksi: ${name} (${label}).`);
  };

  if (useGps && navigator.geolocation) {
    try {
      const pos = await new Promise((resolve, reject) =>
        navigator.geolocation.getCurrentPosition(resolve, reject, {
          enableHighAccuracy: false,
          timeout: 7000,
          maximumAge: 600000,
        }),
      );
      const lat = pos.coords.latitude;
      const lng = pos.coords.longitude;
      let cityName = '';
      try {
        const rev = await fetch(
          `https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=${lat}&longitude=${lng}&localityLanguage=id`,
        ).then((r) => r.json());
        cityName = rev.city || rev.locality || rev.principalSubdivision || '';
      } catch {}
      await applyDetected(lat, lng, cityName, tzFallback, 'GPS Perangkat');
      return true;
    } catch {}
  }

  // Automatic IP geolocation fallback (works everywhere without permission popup)
  try {
    const ipData = await fetch('https://ipwho.is/').then((r) => r.json());
    if (ipData && ipData.success !== false && typeof ipData.latitude === 'number') {
      const tz =
        typeof ipData.timezone?.offset === 'number'
          ? Math.round(ipData.timezone.offset / 3600)
          : tzFallback;
      await applyDetected(
        ipData.latitude,
        ipData.longitude,
        ipData.city || ipData.region || '',
        tz,
        'Lokasi Otomatis',
      );
      return true;
    }
  } catch {}
  if (!silent) showBanner('Lokasi belum terdeteksi. Izinkan GPS atau pilih kota secara manual.', true);
  return false;
}

function bindEvents() {
  const citySel = $('citySelect');
  for (const c of INDONESIAN_CITIES) {
    const opt = document.createElement('option');
    opt.value = c.name;
    opt.textContent = c.name;
    citySel.appendChild(opt);
  }
  citySel.addEventListener('change', async () => {
    const found =
      (customDetectedCity && customDetectedCity.name === citySel.value
        ? customDetectedCity
        : null) || INDONESIAN_CITIES.find((c) => c.name === citySel.value);
    if (!found) return;
    state.city = found;
    await loadPrayerTimes();
    if (state.user) await saveSettingsToCloud();
  });

  const detectBtn = $('detectLocationBtn');
  if (detectBtn) {
    detectBtn.addEventListener('click', () => detectUserLocationWeb({ useGps: true, silent: false }));
  }

  $('themeToggleBtn').addEventListener('click', () => {
    state.darkMode = !state.darkMode;
    document.documentElement.setAttribute('data-theme', state.darkMode ? 'dark' : 'light');
    $('themeToggleBtn').textContent = state.darkMode ? '☀️' : '🌙';
  });

  $('authBtn').addEventListener('click', async () => {
    if (state.user) {
      await signOut(auth);
      showBanner('Berhasil keluar dari akun Google.');
    } else {
      await ensureSignedIn();
    }
  });

  document.querySelectorAll('.dock-btn').forEach((btn) =>
    btn.addEventListener('click', () => switchTab(btn.dataset.tab)),
  );
  document.querySelectorAll('[data-jump]').forEach((btn) =>
    btn.addEventListener('click', () => switchTab(btn.dataset.jump)),
  );

  $('quickWallpaperBtn').addEventListener('click', () => switchTab('wallpaper'));

  // Inspirasi Harian tabs
  document.querySelectorAll('[data-insp]').forEach((btn) =>
    btn.addEventListener('click', () => {
      state.inspTab = btn.dataset.insp;
      renderBeranda();
    }),
  );
  $('homeInspNextBtn').addEventListener('click', () => {
    state.inspIdx += 1;
    renderBeranda();
  });
  $('homeInspWallpaperBtn').addEventListener('click', () => {
    const q = QURAN_QUOTES[(new Date().getDate() + state.inspIdx) % QURAN_QUOTES.length];
    state.wallpaperQuoteId = q.id;
    switchTab('wallpaper');
    renderWallpaperControls();
    renderWallpaperCanvas();
  });

  // Wallpaper Studio controls
  $('wallpaperQuoteSelect').addEventListener('change', (e) => {
    state.wallpaperQuoteId = e.target.value;
    renderWallpaperCanvas();
  });
  $('wpShowSchedule').addEventListener('change', (e) => {
    state.wpShowSchedule = e.target.checked;
    renderWallpaperCanvas();
  });
  $('wpShowDate').addEventListener('change', (e) => {
    state.wpShowDate = e.target.checked;
    renderWallpaperCanvas();
  });
  $('wpShowArabic').addEventListener('change', (e) => {
    state.wpShowArabic = e.target.checked;
    renderWallpaperCanvas();
  });
  $('shuffleWallpaperQuoteBtn').addEventListener('click', () => {
    const idx = QURAN_QUOTES.findIndex((q) => q.id === state.wallpaperQuoteId);
    state.wallpaperQuoteId = QURAN_QUOTES[(idx + 1) % QURAN_QUOTES.length].id;
    renderWallpaperControls();
    renderWallpaperCanvas();
  });
  $('downloadWallpaperBtn').addEventListener('click', () => {
    renderWallpaperCanvas();
    const canvas = $('wallpaperCanvas');
    const filename = `sakinah-wallpaper-${state.wallpaperQuoteId}.png`;
    const finishFallback = (url) => {
      const link = document.createElement('a');
      link.href = url;
      link.download = filename;
      link.rel = 'noopener';
      link.style.display = 'none';
      document.body.appendChild(link);
      link.click();
      setTimeout(() => {
        document.body.removeChild(link);
        if (url.startsWith('blob:')) URL.revokeObjectURL(url);
      }, 4000);
      showBanner('Wallpaper HD 9:16 (PNG) sedang diunduh! Siap dipasang sebagai Lock Screen / Home Screen.');
    };

    if (canvas.toBlob) {
      canvas.toBlob((blob) => {
        if (!blob) {
          finishFallback(canvas.toDataURL('image/png'));
          return;
        }
        const blobUrl = URL.createObjectURL(blob);
        finishFallback(blobUrl);
      }, 'image/png');
    } else {
      finishFallback(canvas.toDataURL('image/png'));
    }
  });

  // Alarm settings
  $('alarmMasterToggle').addEventListener('change', (e) => {
    state.alarmEnabled = e.target.checked;
  });
  $('adzanSoundSelect').addEventListener('change', (e) => {
    state.selectedAdzanSound = e.target.value;
  });
  $('testAlarmSoundBtn').addEventListener('click', () => {
    playAlarmChime(state.selectedAdzanSound);
    showBanner('Memutar uji nada alarm pengingat waktu sholat...');
  });
  $('saveAlarmSettingsBtn').addEventListener('click', async () => {
    await saveSettingsToCloud();
    showBanner('Pengaturan alarm pra-adzan berhasil disimpan ke akun Google.');
  });

  $('notifBtn').addEventListener('click', async () => {
    if (!('Notification' in window)) {
      showBanner('Browser ini tidak mendukung notifikasi web.', true);
      return;
    }
    const perm = await Notification.requestPermission();
    showBanner(
      perm === 'granted' ? 'Notifikasi alarm waktu sholat aktif di browser ini.' : 'Izin notifikasi belum diberikan.',
      perm !== 'granted',
    );
  });

  // Lock screen controls
  $('lockToggle').addEventListener('change', async (e) => {
    state.lockScreenEnabled = e.target.checked;
    if (state.user) await saveSettingsToCloud();
    checkLockScreenAndAlerts();
  });
  $('previewLockBtn').addEventListener('click', () => {
    state.forcePreviewLock = true;
    state.snoozeUntilMs = 0;
    checkLockScreenAndAlerts();
  });
  $('lockPhotoInput').addEventListener('change', async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      const dataUrl = await compressImageFile(file);
      state.pendingLockPhotoDataUrl = dataUrl;
      $('lockPhotoPreview').src = dataUrl;
      $('lockPhotoPreview').classList.remove('hidden');
      $('unlockConfirmBtn').classList.remove('hidden');
    } catch (err) {
      showBanner(err.message, true);
    }
  });
  $('unlockConfirmBtn').addEventListener('click', async () => {
    if (!state.pendingLockPhotoDataUrl) return;
    const prayerKey = $('prayerLockOverlay').dataset.prayerKey || 'subuh';
    const ok = await savePrayerLogToCloud({
      prayerKey,
      status: 'completed',
      photoDataUrl: state.pendingLockPhotoDataUrl,
    });
    if (ok) {
      $('lockPhotoPreview').classList.add('hidden');
      $('unlockConfirmBtn').classList.add('hidden');
      showBanner('Alhamdulillah! Bukti foto sholat tersimpan & layar terbuka.');
    }
  });
  $('lockSnoozeBtn').addEventListener('click', () => {
    state.forcePreviewLock = false;
    state.snoozeUntilMs = Date.now() + 5 * 60 * 1000;
    checkLockScreenAndAlerts();
    showBanner('Layar kunci ditunda 5 menit. Segera tunaikan sholat ya.');
  });
  $('lockUdzurBtn').addEventListener('click', async () => {
    const prayerKey = $('prayerLockOverlay').dataset.prayerKey || 'subuh';
    const ok = await savePrayerLogToCloud({
      prayerKey,
      status: 'udzur',
      photoDataUrl: '',
      note: 'Udzur syar\'i',
    });
    if (ok) showBanner('Status udzur syar\'i dicatat & layar terbuka.');
  });

  // Manual photo modal
  $('closeModalBtn').addEventListener('click', () => $('photoModal').classList.add('hidden'));
  $('modalPhotoInput').addEventListener('change', async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const dataUrl = await compressImageFile(file);
    $('modalPhotoPreview').src = dataUrl;
    $('modalPhotoPreview').classList.remove('hidden');
  });
  $('saveModalPhotoBtn').addEventListener('click', async () => {
    const dataUrl = $('modalPhotoPreview').src || '';
    if (!dataUrl.startsWith('data:image/')) {
      showBanner('Lampirkan foto bukti sholat terlebih dahulu.', true);
      return;
    }
    const ok = await savePrayerLogToCloud({
      prayerKey: state.manualUploadPrayerKey || 'subuh',
      status: 'completed',
      photoDataUrl: dataUrl,
      note: $('modalNoteInput').value.trim(),
    });
    if (ok) {
      $('photoModal').classList.add('hidden');
      showBanner('Alhamdulillah! Bukti sholat berhasil disimpan.');
    }
  });

  // Quotes actions
  $('nextQuoteBtn').addEventListener('click', () => {
    state.currentQuoteIndex += 1;
    renderQuotes();
  });
  $('favQuoteBtn').addEventListener('click', () => {
    const pool = getFilteredQuotes();
    toggleFavoriteQuote(pool[state.currentQuoteIndex % pool.length] || QURAN_QUOTES[0]);
  });
  $('quoteToWallpaperBtn').addEventListener('click', () => {
    const pool = getFilteredQuotes();
    const q = pool[state.currentQuoteIndex % pool.length] || QURAN_QUOTES[0];
    state.wallpaperQuoteId = q.id;
    switchTab('wallpaper');
    renderWallpaperControls();
    renderWallpaperCanvas();
  });
  $('copyQuoteBtn').addEventListener('click', async () => {
    const pool = getFilteredQuotes();
    const q = pool[state.currentQuoteIndex % pool.length] || QURAN_QUOTES[0];
    await navigator.clipboard.writeText(`${q.arabic}\n\n"${q.translation}"\n— QS. ${q.surah}: ${q.ayahNumber}`);
    showBanner('Ayat Al-Qur\'an disalin ke clipboard.');
  });

  // Tilawah stopwatch
  $('tilawahTimerBtn').addEventListener('click', () => {
    state.tilawahRunning = !state.tilawahRunning;
    showBanner(state.tilawahRunning ? 'Timer tilawah dimulai.' : 'Timer tilawah dijeda.');
  });

  // Tasbih & Zakat
  $('tasbihPresetSelect').addEventListener('change', async (e) => {
    const preset = DZIKIR_PRESETS.find((d) => d.id === e.target.value) || DZIKIR_PRESETS[0];
    state.tasbihPreset = preset.id;
    state.tasbihTarget = preset.target;
    renderKiblatTasbihZakat();
    if (state.user) await saveSettingsToCloud();
  });
  $('tasbihCountBtn').addEventListener('click', async () => {
    state.tasbihCount += 1;
    if (navigator.vibrate) navigator.vibrate(18);
    renderKiblatTasbihZakat();
    if (state.user && state.tasbihCount % 5 === 0) await saveSettingsToCloud();
  });
  $('tasbihSaveBtn').addEventListener('click', async () => {
    await saveSettingsToCloud();
    showBanner('Progres tasbih disimpan ke akun kamu.');
  });
  $('tasbihResetBtn').addEventListener('click', async () => {
    state.tasbihCount = 0;
    renderKiblatTasbihZakat();
    if (state.user) await saveSettingsToCloud();
  });

  $('enableCompassBtn').addEventListener('click', async () => {
    if (typeof DeviceOrientationEvent !== 'undefined' && typeof DeviceOrientationEvent.requestPermission === 'function') {
      const perm = await DeviceOrientationEvent.requestPermission();
      if (perm !== 'granted') {
        showBanner('Izin sensor kompas ditolak.', true);
        return;
      }
    }
    window.addEventListener('deviceorientation', (ev) => {
      state.compassHeading = ev.webkitCompassHeading ?? (ev.alpha != null ? 360 - ev.alpha : 0);
      renderKiblatTasbihZakat();
    });
    showBanner('Sensor kompas perangkat diaktifkan.');
  });

  document.querySelectorAll('[data-zmode]').forEach((btn) =>
    btn.addEventListener('click', () => {
      state.zakatMode = btn.dataset.zmode;
      document.querySelectorAll('[data-zmode]').forEach((b) =>
        b.classList.toggle('active', b === btn),
      );
      renderKiblatTasbihZakat();
    }),
  );
  ['zakatIncomeInput', 'zakatBonusInput', 'zakatDebtInput'].forEach((id) =>
    $(id).addEventListener('input', renderKiblatTasbihZakat),
  );

  // Live Makkah 24/7 Fullscreen Wallpaper Mode
  const streamSel = $('makkahStreamSelect');
  for (const s of MAKKAH_LIVE_STREAMS) {
    const opt = document.createElement('option');
    opt.value = s.id;
    opt.textContent = s.label;
    streamSel.appendChild(opt);
  }

  function applyMakkahStream(streamId) {
    const found = MAKKAH_LIVE_STREAMS.find((s) => s.id === streamId) || MAKKAH_LIVE_STREAMS[0];
    const iframe = $('liveMakkahIframe');
    $('openMakkahYoutubeLink').href = found.watchUrl;
    if (found.embedUrl) {
      iframe.src = found.embedUrl;
      iframe.classList.remove('hidden');
    } else {
      iframe.src = '';
      iframe.classList.add('hidden');
    }
  }

  function openLiveMakkahMode() {
    const q = QURAN_QUOTES.find((x) => x.id === state.wallpaperQuoteId) || QURAN_QUOTES[0];
    $('liveMakkahArabic').textContent = q.arabic;
    $('liveMakkahTrans').textContent = `"${q.translation}"`;
    $('liveMakkahRef').textContent = `QS. ${q.surah}: ${q.ayahNumber}`;
    applyMakkahStream(streamSel.value || MAKKAH_LIVE_STREAMS[0].id);
    $('liveMakkahOverlay').classList.remove('hidden');
  }

  function closeLiveMakkahMode() {
    $('liveMakkahOverlay').classList.add('hidden');
    $('liveMakkahIframe').src = '';
    if (document.fullscreenElement) {
      document.exitFullscreen().catch(() => {});
    }
  }

  $('openLiveMakkahHeroBtn').addEventListener('click', openLiveMakkahMode);
  $('openLiveMakkahWpBtn').addEventListener('click', openLiveMakkahMode);
  $('closeLiveMakkahBtn').addEventListener('click', closeLiveMakkahMode);
  streamSel.addEventListener('change', (e) => applyMakkahStream(e.target.value));
  $('makkahFullscreenBtn').addEventListener('click', () => {
    const el = $('liveMakkahOverlay');
    if (!document.fullscreenElement && el.requestFullscreen) {
      el.requestFullscreen().catch(() => {});
    } else if (document.fullscreenElement) {
      document.exitFullscreen().catch(() => {});
    }
  });
}

function updateMakkahClockOverlay() {
  const overlay = $('liveMakkahOverlay');
  if (!overlay || overlay.classList.contains('hidden')) return;
  const now = new Date();
  const makkahStr = new Intl.DateTimeFormat('id-ID', {
    timeZone: 'Asia/Riyadh',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
    hour12: false,
  }).format(now);
  $('makkahClockBadge').textContent = `Waktu Makkah: ${makkahStr} AST`;
  const { next } = getCurrentAndNextPrayer();
  $('liveMakkahCountdown').textContent = `Menuju Sholat ${next.label} (${state.city.name}) • ${formatCountdown(next.diffSecs)}`;
}

bindEvents();
await loadPrayerTimes();
detectUserLocationWeb({ useGps: false, silent: true }).catch(() => {});
setInterval(() => {
  checkLockScreenAndAlerts();
  updateMakkahClockOverlay();
  if (state.tilawahRunning) {
    state.tilawahSeconds += 1;
    const mm = String(Math.floor(state.tilawahSeconds / 60)).padStart(2, '0');
    const ss = String(state.tilawahSeconds % 60).padStart(2, '0');
    $('tilawahTimerBtn').textContent = `⏸ Tilawah ${mm}:${ss}`;
  }
}, 1000);
