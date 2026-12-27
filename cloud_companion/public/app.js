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
  DZIKIR_PRESETS,
  INDONESIAN_CITIES,
  MOODS,
  PRAYERS,
  QURAN_QUOTES,
  calculateQiblaBearing,
  fetchPrayerTimes,
  getLocalDateKey,
  hhmmToMinutes,
} from './quran-data.js';

// Normalize 127.0.0.1 to localhost before Firebase Auth sign-in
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

// Application state
const state = {
  user: null,
  activeTab: 'jadwal',
  city: INDONESIAN_CITIES[0],
  prayerSource: 'Kemenag RI',
  hijriDate: '',
  prayerTimes: {
    subuh: '04:22',
    dzuhur: '11:57',
    ashar: '15:23',
    maghrib: '18:10',
    isya: '19:26',
  },
  lockScreenEnabled: true,
  reminderMinutesBefore: 10,
  snoozeUntilMs: 0,
  forcePreviewLock: false,
  selectedMood: 'semua',
  currentQuoteIndex: new Date().getDate() % QURAN_QUOTES.length,
  tasbihPreset: DZIKIR_PRESETS[0].id,
  tasbihCount: 0,
  tasbihTarget: 33,
  compassHeading: 0,
  prayerLogs: new Map(), // docId -> PrayerLog
  favoriteQuotes: new Map(), // quoteId -> FavoriteQuote
  pendingLockPhotoDataUrl: '',
  manualUploadPrayerKey: null,
  notifiedKeys: new Set(),
};

let unsubLogs = null;
let unsubFavs = null;
let unsubSettings = null;

// DOM helpers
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
    const provider = new GoogleAuthProvider();
    const res = await signInWithPopup(auth, provider);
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
      showBanner(
        'Popup masuk Google diblokir atau ditutup. Silakan buka di browser penuh untuk masuk.',
        true,
        true,
      );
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

// Image compression to JPEG data URL (< ~120 KB)
function compressImageFile(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onerror = () => reject(new Error('Gagal membaca gambar'));
    reader.onload = () => {
      const img = new Image();
      img.onerror = () => reject(new Error('Format gambar tidak valid'));
      img.onload = () => {
        const maxSide = 720;
        let { width, height } = img;
        if (width > maxSide || height > maxSide) {
          const scale = maxSide / Math.max(width, height);
          width = Math.round(width * scale);
          height = Math.round(height * scale);
        }
        const canvas = document.createElement('canvas');
        canvas.width = width;
        canvas.height = height;
        const ctx = canvas.getContext('2d');
        ctx.drawImage(img, 0, 0, width, height);
        let quality = 0.68;
        let dataUrl = canvas.toDataURL('image/jpeg', quality);
        while (dataUrl.length > 180000 && quality > 0.25) {
          quality -= 0.1;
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
  let next = null;

  for (const p of PRAYERS) {
    const mins = hhmmToMinutes(state.prayerTimes[p.key]);
    if (nowMins >= mins) {
      current = p;
    } else if (!next) {
      next = { ...p, time: state.prayerTimes[p.key], diffSecs: mins * 60 - nowSecs };
    }
  }
  if (!next) {
    const subuhMins = hhmmToMinutes(state.prayerTimes.subuh) + 24 * 60;
    next = {
      ...PRAYERS[0],
      time: state.prayerTimes.subuh,
      diffSecs: subuhMins * 60 - nowSecs,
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

  // Browser notification when entering prayer time
  if (
    'Notification' in window &&
    Notification.permission === 'granted' &&
    current
  ) {
    const notifyId = `${getLocalDateKey()}_${current.key}`;
    const log = getTodayLog(current.key);
    if (!log && !state.notifiedKeys.has(notifyId)) {
      const prayerMins = hhmmToMinutes(state.prayerTimes[current.key]);
      const now = new Date();
      const nowMins = now.getHours() * 60 + now.getMinutes();
      if (nowMins - prayerMins >= 0 && nowMins - prayerMins <= 2) {
        state.notifiedKeys.add(notifyId);
        new Notification(`Waktu Sholat ${current.label} telah tiba`, {
          body: 'Tunaikan sholat dan lampirkan foto bukti sholat di Sakinah untuk membuka layar kunci.',
        });
      }
    }
  }

  // Lock screen check: active prayer entered, lock enabled, not logged yet, not snoozed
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
    $('lockPrayerSub').textContent = `Waktu ${activePrayer.label} masuk pukul ${state.prayerTimes[activePrayer.key]} (${state.city.name}). Lampirkan foto bukti sholat (sajadah/mukena/masjid) untuk membuka layar.`;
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

function renderSchedule() {
  const { current } = getCurrentAndNextPrayer();
  $('citySelect').value = state.city.name;
  $('heroMeta').textContent = `${state.city.name} • ${state.hijriDate || new Date().toLocaleDateString('id-ID', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' })} • ${state.prayerSource}`;
  $('lockToggle').checked = state.lockScreenEnabled;

  const list = $('prayerList');
  list.innerHTML = '';
  for (const p of PRAYERS) {
    const log = getTodayLog(p.key);
    const isCurrent = current?.key === p.key;
    const isDone = log && (log.status === 'completed' || log.status === 'udzur');
    const row = document.createElement('div');
    row.className = `prayer-row${isDone ? ' done' : isCurrent ? ' active-now' : ''}`;

    const left = document.createElement('div');
    left.innerHTML = `<div class="prayer-name">${p.label} <span class="arabic" style="font-size:1rem;color:var(--muted);margin-left:6px;">${p.arabic}</span></div>
      <div style="font-size:0.78rem;color:var(--muted);margin-top:2px;">${
        log?.status === 'completed'
          ? 'Tercatat dengan bukti foto'
          : log?.status === 'udzur'
          ? 'Dicatat udzur syar\'i'
          : isCurrent
          ? 'Waktu aktif saat ini'
          : 'Belum ditunaikan'
      }</div>`;

    const right = document.createElement('div');
    right.style.display = 'flex';
    right.style.alignItems = 'center';
    right.style.gap = '10px';

    if (log?.photoDataUrl) {
      const img = document.createElement('img');
      img.src = log.photoDataUrl;
      img.alt = `Bukti sholat ${p.label}`;
      img.className = 'proof-thumb';
      right.appendChild(img);
    }

    const timeEl = document.createElement('span');
    timeEl.className = 'prayer-time';
    timeEl.textContent = state.prayerTimes[p.key];
    right.appendChild(timeEl);

    const actionBtn = document.createElement('button');
    actionBtn.className = isDone ? 'btn btn-outline' : 'btn btn-primary';
    actionBtn.style.padding = '7px 12px';
    actionBtn.style.fontSize = '0.78rem';
    actionBtn.textContent = isDone ? 'Ubah Foto' : 'Foto Sholat';
    actionBtn.addEventListener('click', () => openPhotoModal(p.key));
    right.appendChild(actionBtn);

    row.appendChild(left);
    row.appendChild(right);
    list.appendChild(row);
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
  const isFav = state.favoriteQuotes.has(quote.id);
  $('favQuoteBtn').textContent = isFav ? '★ Tersimpan di Favorit' : '☆ Simpan Favorit';

  // Daily spotlight quote on Jadwal tab
  const daily = QURAN_QUOTES[new Date().getDate() % QURAN_QUOTES.length];
  $('homeQuoteArabic').textContent = daily.arabic;
  $('homeQuoteId').textContent = `"${daily.translation}"`;
  $('homeQuoteRef').textContent = `QS. ${daily.surah}: ${daily.ayahNumber}`;

  // Favorites list
  const favList = $('favoritesList');
  favList.innerHTML = '';
  if (state.favoriteQuotes.size === 0) {
    favList.innerHTML = `<p style="color:var(--muted);font-size:0.88rem;margin:0;">${
      state.user
        ? 'Belum ada ayat favorit. Klik "Simpan Favorit" pada ayat yang menyentuh hatimu.'
        : 'Masuk dengan Google saat menyimpan ayat favorit agar tersinkron di semua perangkat.'
    }</p>`;
  } else {
    for (const fq of state.favoriteQuotes.values()) {
      const item = document.createElement('div');
      item.className = 'prayer-row';
      item.style.flexDirection = 'column';
      item.style.alignItems = 'stretch';

      const arEl = document.createElement('div');
      arEl.className = 'arabic';
      arEl.style.fontSize = '1.3rem';
      arEl.style.textAlign = 'right';
      arEl.style.color = 'var(--emerald-deep)';
      arEl.textContent = fq.arabic;

      const trEl = document.createElement('div');
      trEl.style.fontSize = '0.88rem';
      trEl.style.lineHeight = '1.5';
      trEl.textContent = `"${fq.translation}"`;

      const foot = document.createElement('div');
      foot.style.display = 'flex';
      foot.style.justifyContent = 'space-between';
      foot.style.alignItems = 'center';
      foot.style.marginTop = '6px';

      const refSpan = document.createElement('span');
      refSpan.className = 'quote-ref';
      refSpan.textContent = `QS. ${fq.surah}: ${fq.ayahNumber}`;

      const delBtn = document.createElement('button');
      delBtn.className = 'btn btn-danger';
      delBtn.style.padding = '5px 10px';
      delBtn.style.fontSize = '0.75rem';
      delBtn.textContent = 'Hapus';
      delBtn.addEventListener('click', () =>
        toggleFavoriteQuote({ ...fq, id: fq.quoteId }),
      );

      foot.appendChild(refSpan);
      foot.appendChild(delBtn);
      item.appendChild(arEl);
      item.appendChild(trEl);
      item.appendChild(foot);
      favList.appendChild(item);
    }
  }
}

function renderTracker() {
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

  // Compute streak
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
  $('statStreak').textContent = `${streak} hari`;
  $('statPhotos').textContent = String(totalWithPhoto);

  // 7-day bars
  const bars = $('weekBars');
  bars.innerHTML = '';
  const dayNames = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
  for (let offset = 6; offset >= 0; offset -= 1) {
    const dt = new Date();
    dt.setDate(dt.getDate() - offset);
    const key = getLocalDateKey(dt);
    const cnt = Math.min(5, byDate.get(key) || 0);
    const col = document.createElement('div');
    col.className = 'bar-col';

    const cntDiv = document.createElement('div');
    cntDiv.style.fontSize = '0.72rem';
    cntDiv.style.fontWeight = '700';
    cntDiv.style.color = 'var(--emerald-deep)';
    cntDiv.textContent = String(cnt);

    const fill = document.createElement('div');
    fill.className = 'bar-fill';
    fill.style.height = `${Math.max(8, (cnt / 5) * 78)}px`;

    const lbl = document.createElement('div');
    lbl.style.fontSize = '0.74rem';
    lbl.style.color = 'var(--muted)';
    lbl.textContent = dayNames[dt.getDay()];

    col.appendChild(cntDiv);
    col.appendChild(fill);
    col.appendChild(lbl);
    bars.appendChild(col);
  }

  // Recent photo gallery
  const gallery = $('photoGallery');
  gallery.innerHTML = '';
  const photoLogs = [...state.prayerLogs.values()]
    .filter((l) => l.photoDataUrl && /^data:image\/(jpeg|jpg|png|webp);base64,/i.test(l.photoDataUrl))
    .sort((a, b) => (b.completedAt || '').localeCompare(a.completedAt || ''))
    .slice(0, 8);
  if (photoLogs.length === 0) {
    const empty = document.createElement('p');
    empty.style.color = 'var(--muted)';
    empty.style.fontSize = '0.86rem';
    empty.style.margin = '0';
    empty.textContent = 'Belum ada foto bukti sholat yang tersimpan.';
    gallery.appendChild(empty);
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
      img.style.borderRadius = '12px';
      img.style.border = '1px solid var(--border)';

      const cap = document.createElement('div');
      cap.style.fontSize = '0.74rem';
      cap.style.fontWeight = '700';
      cap.style.marginTop = '4px';
      cap.style.textTransform = 'capitalize';
      cap.textContent = `${pl.prayerKey} • ${pl.date.slice(5)}`;

      fig.appendChild(img);
      fig.appendChild(cap);
      gallery.appendChild(fig);
    }
  }
}

function renderQiblaAndTasbih() {
  const bearing = calculateQiblaBearing(state.city.lat, state.city.lng);
  $('qiblaDegree').textContent = `${bearing.toFixed(1)}° dari Utara (${state.city.name})`;
  const relAngle = (bearing - state.compassHeading + 360) % 360;
  $('compassArrow').style.transform = `rotate(${relAngle}deg)`;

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
}

function renderAll() {
  renderAuth();
  renderSchedule();
  renderQuotes();
  renderTracker();
  renderQiblaAndTasbih();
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

function downloadQuoteCard() {
  const pool = getFilteredQuotes();
  const quote = pool[state.currentQuoteIndex % pool.length] || QURAN_QUOTES[0];
  const canvas = document.createElement('canvas');
  canvas.width = 1080;
  canvas.height = 1080;
  const ctx = canvas.getContext('2d');

  const grad = ctx.createLinearGradient(0, 0, 1080, 1080);
  grad.addColorStop(0, '#093528');
  grad.addColorStop(1, '#15614a');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 1080, 1080);

  ctx.strokeStyle = 'rgba(246, 220, 163, 0.45)';
  ctx.lineWidth = 4;
  ctx.strokeRect(52, 52, 976, 976);

  ctx.fillStyle = '#f6dca3';
  ctx.font = 'bold 34px sans-serif';
  ctx.textAlign = 'center';
  ctx.fillText('SAKINAH • AYAT AL-QUR\'AN', 540, 145);

  ctx.fillStyle = '#ffffff';
  ctx.font = '56px serif';
  wrapText(ctx, quote.arabic, 540, 340, 860, 88);

  ctx.fillStyle = '#f3e8cf';
  ctx.font = '32px sans-serif';
  wrapText(ctx, `"${quote.translation}"`, 540, 620, 840, 48);

  ctx.fillStyle = '#f6dca3';
  ctx.font = 'bold 34px sans-serif';
  ctx.fillText(`QS. ${quote.surah}: ${quote.ayahNumber}`, 540, 930);

  const link = document.createElement('a');
  link.download = `sakinah-${quote.id}.png`;
  link.href = canvas.toDataURL('image/png');
  link.click();
}

function wrapText(ctx, text, x, y, maxWidth, lineHeight) {
  const words = text.split(' ');
  let line = '';
  let cy = y;
  for (const w of words) {
    const test = line ? `${line} ${w}` : w;
    if (ctx.measureText(test).width > maxWidth && line) {
      ctx.fillText(line, x, cy);
      line = w;
      cy += lineHeight;
    } else {
      line = test;
    }
  }
  if (line) ctx.fillText(line, x, cy);
}

async function loadPrayerTimes() {
  const res = await fetchPrayerTimes(new Date(), state.city);
  state.prayerTimes = res.times;
  state.prayerSource = res.source;
  state.hijriDate = res.hijri;
  renderAll();
}

// Wire UI events
function bindEvents() {
  // Cities dropdown
  const citySel = $('citySelect');
  for (const c of INDONESIAN_CITIES) {
    const opt = document.createElement('option');
    opt.value = c.name;
    opt.textContent = c.name;
    citySel.appendChild(opt);
  }
  citySel.addEventListener('change', async () => {
    const found = INDONESIAN_CITIES.find((c) => c.name === citySel.value);
    if (!found) return;
    state.city = found;
    await loadPrayerTimes();
    if (state.user) await saveSettingsToCloud();
  });

  // Auth button
  $('authBtn').addEventListener('click', async () => {
    if (state.user) {
      await signOut(auth);
      showBanner('Berhasil keluar dari akun Google.');
    } else {
      await ensureSignedIn();
    }
  });

  // Tabs
  document.querySelectorAll('.tab-btn').forEach((btn) => {
    btn.addEventListener('click', () => {
      state.activeTab = btn.dataset.tab;
      document.querySelectorAll('.tab-btn').forEach((b) => b.classList.toggle('active', b === btn));
      document.querySelectorAll('.tab-panel').forEach((panel) => {
        panel.classList.toggle('hidden', panel.id !== `tab-${state.activeTab}`);
      });
    });
  });

  // Notification permission
  $('notifBtn').addEventListener('click', async () => {
    if (!('Notification' in window)) {
      showBanner('Browser ini tidak mendukung notifikasi web.', true);
      return;
    }
    const perm = await Notification.requestPermission();
    showBanner(
      perm === 'granted'
        ? 'Pengingat notifikasi waktu sholat aktif di browser ini.'
        : 'Izin notifikasi belum diberikan.',
      perm !== 'granted',
    );
  });

  // Lock screen toggle & preview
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

  // Lock screen photo input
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
    const q = pool[state.currentQuoteIndex % pool.length] || QURAN_QUOTES[0];
    toggleFavoriteQuote(q);
  });
  $('copyQuoteBtn').addEventListener('click', async () => {
    const pool = getFilteredQuotes();
    const q = pool[state.currentQuoteIndex % pool.length] || QURAN_QUOTES[0];
    await navigator.clipboard.writeText(
      `${q.arabic}\n\n"${q.translation}"\n— QS. ${q.surah}: ${q.ayahNumber}`,
    );
    showBanner('Ayat Al-Qur\'an disalin ke clipboard.');
  });
  $('downloadCardBtn').addEventListener('click', downloadQuoteCard);

  // Tasbih actions
  $('tasbihPresetSelect').addEventListener('change', async (e) => {
    const preset = DZIKIR_PRESETS.find((d) => d.id === e.target.value) || DZIKIR_PRESETS[0];
    state.tasbihPreset = preset.id;
    state.tasbihTarget = preset.target;
    renderQiblaAndTasbih();
    if (state.user) await saveSettingsToCloud();
  });
  $('tasbihCountBtn').addEventListener('click', async () => {
    state.tasbihCount += 1;
    if (navigator.vibrate) navigator.vibrate(18);
    renderQiblaAndTasbih();
    if (state.user && state.tasbihCount % 5 === 0) await saveSettingsToCloud();
  });
  $('tasbihSaveBtn').addEventListener('click', async () => {
    await saveSettingsToCloud();
    showBanner('Progres tasbih disimpan ke akun kamu.');
  });
  $('tasbihResetBtn').addEventListener('click', async () => {
    state.tasbihCount = 0;
    renderQiblaAndTasbih();
    if (state.user) await saveSettingsToCloud();
  });

  // Compass sensor
  $('enableCompassBtn').addEventListener('click', async () => {
    if (typeof DeviceOrientationEvent !== 'undefined' && typeof DeviceOrientationEvent.requestPermission === 'function') {
      const perm = await DeviceOrientationEvent.requestPermission();
      if (perm !== 'granted') {
        showBanner('Izin sensor kompas ditolak.', true);
        return;
      }
    }
    window.addEventListener('deviceorientation', (ev) => {
      const heading = ev.webkitCompassHeading ?? (ev.alpha != null ? 360 - ev.alpha : 0);
      state.compassHeading = heading;
      renderQiblaAndTasbih();
    });
    showBanner('Sensor kompas perangkat diaktifkan.');
  });
}

bindEvents();
await loadPrayerTimes();
setInterval(checkLockScreenAndAlerts, 1000);
