(() => {
  "use strict";

  const BANDS = {
    delta: { beat: 2.5, carrier: 136.1, lobes: 4, zh: "Delta · 深睡休整", en: "Delta · Deep Settling", colorLight: "#5D42A6", colorNight: "#BAA3FF" },
    theta: { beat: 6.0, carrier: 174.0, lobes: 6, zh: "Theta · 浅眠冥想", en: "Theta · Soft Drift", colorLight: "#B8492A", colorNight: "#F29476" },
    alpha: { beat: 10.0, carrier: 216.0, lobes: 8, zh: "Alpha · 松弛心流", en: "Alpha · Calm Flow", colorLight: "#1C6261", colorNight: "#72D6CF" },
    gamma: { beat: 40.0, carrier: 256.0, lobes: 10, zh: "Gamma · 清澈聚焦", en: "Gamma · Crisp Focus", colorLight: "#235D8D", colorNight: "#78BAFA" }
  };

  const WASHES = [
    { id: "rain", zh: "檐雨棕红", en: "Roofline Brown", cutoff: 340, gain: 0.16, pure: false },
    { id: "breeze", zh: "溪风粉红", en: "Stream Pink", cutoff: 950, gain: 0.12, pure: false },
    { id: "kiln", zh: "陶窑泛音", en: "Kiln Fifths", cutoff: 620, gain: 0.08, pure: false },
    { id: "pure", zh: "纯自然声床", en: "Pure Wash", cutoff: 420, gain: 0.15, pure: true }
  ];

  const COPY = {
    zh: {
      brandName: "咩哞", brandSub: " · Mie & Mou",
      navField: "声场试听", navPreview: "实机预览", navPillars: "四重声波", navLab: "声学实验室", navStudio: "← 磨石工坊", navMoss: "摸索台灯", navKb: "Mosto键盘", tfNav: "TestFlight",
      themeBtn: "夜色", themeDayBtn: "昼瓷",
      heroTitle: "把安静调到刚刚好的频率",
      tfBtn: "免费加入 TestFlight 公测", previewBtn: "三页实机预览 →", dragHint: "左右拖动调频",
      trust1: "1.5–42 Hz 实时合成", trust2: "28 首零订阅室内乐", trust3: "纯离线 · 0 账号上传",
      subDelta: "2.5 Hz 深睡", subTheta: "6.0 Hz 放空", subAlpha: "10 Hz 专注", subGamma: "40 Hz 清醒",
      playBtn: "开启离线试听", pauseBtn: "暂停试听", frissonBtn: "按住释放和声", frissonCharging: "蓄力和声中...",
      routeHeadphone: "耳机立体声", routeSpeaker: "外放轻柔脉动",
      previewTitle: "三页 iPhone 声学工坊", previewLead: "点选图标卡片或机内底栏，直接试听室乐与 OLED 暗屏",
      m1Title: "声场 · 共振驻波盘", m1Desc: "1.5–42 Hz 无级微调 · 立体声差频",
      m2Title: "声库 · 28 首双语室乐", m2Desc: "毛毡钢琴 · 大提琴 · 竖琴可点击试听",
      m3Title: "工坊 · OLED 琥珀暗屏", m3Desc: "#000000 护眼夜灯 · 4:5 静听明信片",
      mockFieldHead: "声场 · Field", mockStereoOn: "耳机双耳差频已开启", mockLocalDsp: "本机合成",
      mockLibHead: "声库 · Library", mockTapPlay: "点曲目试听",
      track1T: "毛毡钢琴 · 暮色前奏", track1S: "Felt Piano · 44 声部",
      track2T: "大提琴独奏 · 静夜赋格", track2S: "Cello · 低频共振",
      track3T: "竖琴泛音 · 檐下细雨", track3S: "Harp · 定时渐弱",
      mockAtHead: "工坊 · OLED 夜灯", mockTonight: "今晚静听 · 25 分钟", mockOledNote: "纯黑护眼暗屏 · 仅留本机",
      tabField: "声场", tabLib: "声库", tabAtelier: "工坊",
      pillarsTitle: "四重声波频段图谱", pillarsLead: "点击波形直接切频并释放和声",
      cardDelta: "深睡休整", cardTheta: "午休放空", cardAlpha: "看书专注", cardGamma: "清醒提神",
      techTitle: "本机声学交互实验室", techLead: "轻哼锁定基频与 1080×1350 明信片离屏渲染全在本机内存完成",
      humTitle: "轻哼基频锁定", humBadge: "1 : 1.5 纯五度", humDefault: "自然中音 174 Hz → 锁定 261 Hz 纯五度共振",
      humLow: "110 Hz 低音", humMid: "174 Hz 中音", humHigh: "220 Hz 高音",
      pcTitle: "1080×1350 共振明信片", pcBadge: "4 : 5 离线 PNG", pcFoot: "静听 25 分钟 · 1080×1350",
      pcDay: "昼瓷冷白", pcOled: "OLED 纯黑", pcExport: "离线生成 1080×1350 PNG",
      vaultTitle: "今晚把 28 首离线室乐与驻波盘带回床头",
      vaultLead: "免费加入 TestFlight 体验完整版 · 纯离线无广告 · 无订阅内购",
      goMoss: "进入摸索台灯官网 →", goKb: "进入 Mosto键盘官网 →",
      stickyText: "咩哞 · 离线声波与 28 首室内乐", stickyBtn: "开启试听",
      safetyStrong: "非医疗艺术边界与收听留意（App Store 1.4.1）",
      safetyText: "咩哞（Mie & Mou）为纯离线感官声音艺术与日常放松陪伴工具，非医疗器械，不用于诊断、治疗、治愈或预防任何生理或心理疾病。若您存在光敏或声敏反应、癫痫病史、耳鸣发作或佩戴植入式助听装置，请在声床抽屉内选用「纯自然声床（无声波脉冲）」或遵医嘱收听 40 Hz 频段；驾驶与机械作业时切勿开启睡前静息或夜灯模式。",
      footerCopy: "© 2026 磨石工坊 · Mosto Works · 咩哞 Mie & Mou",
      linkStudio: "← 磨石工坊总站", linkPrivacy: "隐私声明", linkTerms: "使用条款", linkLicenses: "公版致谢"
    },
    en: {
      brandName: "Mie & Mou", brandSub: "",
      navField: "Sound Field", navPreview: "iOS Preview", navPillars: "Four Bands", navLab: "Acoustic Lab", navStudio: "← Studio", navMoss: "Moss & Otto", navKb: "Mosto Keyboard", tfNav: "TestFlight",
      themeBtn: "Night", themeDayBtn: "Day",
      heroTitle: "Tune stillness to your exact frequency.",
      tfBtn: "Join TestFlight Beta Free", previewBtn: "3-Tab Preview →", dragHint: "Drag horizontally to tune",
      trust1: "1.5–42 Hz Live DSP", trust2: "28 Free Chamber Works", trust3: "100% Offline · Private",
      subDelta: "2.5 Hz Rest", subTheta: "6.0 Hz Drift", subAlpha: "10 Hz Flow", subGamma: "40 Hz Focus",
      playBtn: "Preview Sound", pauseBtn: "Pause Sound", frissonBtn: "Hold Harmonic Bloom", frissonCharging: "Gathering Bloom...",
      routeHeadphone: "Binaural Stereo", routeSpeaker: "Speaker Pulse",
      previewTitle: "Three-Tab iOS Acoustic Atelier", previewLead: "Tap tabs or in-phone bar to audition chamber works & OLED lamp",
      m1Title: "Field · Standing-Wave Dial", m1Desc: "1.5–42 Hz scrubbing · Stereo binaural",
      m2Title: "Library · 28 Chamber Pieces", m2Desc: "Tap tracks to preview felt piano & cello",
      m3Title: "Atelier · OLED Night Lamp", m3Desc: "#000000 eye-safe screen · 4:5 postcards",
      mockFieldHead: "Sound Field", mockStereoOn: "Stereo binaural active", mockLocalDsp: "On-Device",
      mockLibHead: "Library", mockTapPlay: "Tap to preview",
      track1T: "Felt Piano · Dusk Prelude", track1S: "Felt Piano · 44 voices",
      track2T: "Solo Cello · Quiet Fugue", track2S: "Cello · Warm lows",
      track3T: "Harp Harmonics · Eaves Rain", track3S: "Harp · Soft fade-out",
      mockAtHead: "Atelier · OLED Lamp", mockTonight: "Tonight · 25 min", mockOledNote: "Pure-black OLED · Local only",
      tabField: "Field", tabLib: "Library", tabAtelier: "Atelier",
      pillarsTitle: "Four-Band Acoustic Atlas", pillarsLead: "Tap any waveform card to tune and bloom",
      cardDelta: "Deep Settling", cardTheta: "Soft Drift", cardAlpha: "Reading Flow", cardGamma: "Crisp Focus",
      techTitle: "On-Device Acoustic Lab", techLead: "Local RAM pitch tuning & offline 1080×1350 PNG export",
      humTitle: "Hum-to-Tune Pitch Lock", humBadge: "1 : 1.5 Fifth", humDefault: "Mid Voice 174 Hz → Locks 261 Hz Fifth",
      humLow: "110 Hz Low", humMid: "174 Hz Mid", humHigh: "220 Hz High",
      pcTitle: "1080×1350 Keepsake Card", pcBadge: "4 : 5 Offline PNG", pcFoot: "25 min · 1080×1350",
      pcDay: "Porcelain Day", pcOled: "OLED Black", pcExport: "Export 1080×1350 PNG Offline",
      vaultTitle: "Bring 28 offline chamber pieces to your bedside tonight.",
      vaultLead: "Free TestFlight beta · 100% offline · Zero subscriptions",
      goMoss: "Visit Moss & Otto →", goKb: "Visit Mosto Keyboard →",
      stickyText: "Mie & Mou · Offline DSP & 28 Chamber Pieces", stickyBtn: "Preview",
      safetyStrong: "Non-Medical Art Notice (App Store 1.4.1)",
      safetyText: "Mie & Mou is an offline sensory sound-art tool, not a medical device. Consult a clinician before 40 Hz listening or choose Pure Ambient Wash (No Pulse) if you experience epilepsy, active tinnitus, or wear a hearing implant; never use sleep or Night Lamp modes while driving.",
      footerCopy: "© 2026 Mosto Works · Mie & Mou",
      linkStudio: "← Mosto Works", linkPrivacy: "Privacy", linkTerms: "Terms", linkLicenses: "Credits"
    }
  };

  const prefersDark = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches;
  let savedTheme = null, savedLang = null;
  try { savedTheme = localStorage.getItem("mosto-theme"); savedLang = localStorage.getItem("mosto-lang"); } catch (_) {}
  const initNight = savedTheme ? savedTheme === "dark" : Boolean(prefersDark);
  if (initNight) document.documentElement.setAttribute("data-theme", "night");

  const state = {
    lang: savedLang === "en" ? "en" : "zh", night: initNight, band: "alpha", beatHz: 10.0, wash: "breeze",
    headphones: true, playing: false, burstPhase: 0, charging: false, chargeTimer: null, chargeProgress: 0, postcardOled: false,
    ctx: null, master: null, toneGain: null, oscL: null, oscR: null, isoLFO: null, isoGain: null, noiseSource: null, noiseFilter: null, noiseGain: null
  };
  const $ = (id) => document.getElementById(id);
  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

  function activeAccent() { const b = BANDS[state.band]; return state.night ? b.colorNight : b.colorLight; }
  function syncIcons() { document.querySelectorAll(".miemou-icon-sync").forEach((img) => { img.src = state.night ? img.getAttribute("data-dark") : img.getAttribute("data-day"); }); }

  function syncWashButtons() {
    const group = $("washGroup"); if (!group) return;
    if (!group.children.length) {
      const lbl = document.createElement("span"); lbl.className = "wash-label"; lbl.id = "washLabelEl"; lbl.textContent = "声床质地";
      group.appendChild(lbl);
      WASHES.forEach((w) => {
        const btn = document.createElement("button"); btn.type = "button"; btn.className = "pill-btn"; btn.dataset.wash = w.id;
        btn.addEventListener("click", () => { state.wash = w.id; updateUI(); updateAudioParams(); });
        group.appendChild(btn);
      });
    }
    const lblEl = $("washLabelEl"); if (lblEl) lblEl.textContent = state.lang === "zh" ? "声床质地" : "Ambient Bed";
    group.querySelectorAll("button[data-wash]").forEach((btn) => {
      const w = WASHES.find((x) => x.id === btn.dataset.wash); if (!w) return;
      btn.setAttribute("aria-pressed", String(state.wash === w.id));
      btn.textContent = state.lang === "zh" ? w.zh : w.en;
    });
  }

  function updateUI() {
    const dict = COPY[state.lang];
    document.documentElement.lang = state.lang === "zh" ? "zh-Hans" : "en";
    document.querySelectorAll("[data-i18n]").forEach((el) => { const k = el.getAttribute("data-i18n"); if (dict[k] !== undefined) el.textContent = dict[k]; });
    $("playToggle").textContent = state.playing ? dict.pauseBtn : dict.playBtn;
    $("playToggle").setAttribute("aria-pressed", String(state.playing));
    $("frissonBtn").querySelector("[data-i18n]").textContent = state.charging ? dict.frissonCharging : dict.frissonBtn;
    $("routeToggle").textContent = state.headphones ? dict.routeHeadphone : dict.routeSpeaker;
    $("routeToggle").setAttribute("aria-pressed", String(state.headphones));
    $("themeToggle").setAttribute("aria-pressed", String(state.night));
    $("themeToggle").querySelector("span").textContent = state.night ? dict.themeDayBtn : dict.themeBtn;
    $("langToggle").textContent = state.lang === "zh" ? "EN" : "中文";

    const b = BANDS[state.band], w = WASHES.find((x) => x.id === state.wash);
    const hzLabel = w.pure ? (state.lang === "zh" ? w.zh : w.en) : `${state.beatHz.toFixed(1)} Hz`;
    const bandText = w.pure ? (state.lang === "zh" ? "纯自然声床 · 无脉冲" : "Pure Ambient Wash · No Pulse") : (state.lang === "zh" ? b.zh : b.en);
    const wLabel = state.lang === "zh" ? w.zh : w.en;

    $("hzValue").textContent = hzLabel;
    $("bandTitle").textContent = bandText;
    $("washReadout").textContent = w.pure ? (state.lang === "zh" ? `${wLabel} · 无周期脉冲` : `${wLabel} · No Pulse`) : (state.lang === "zh" ? `${wLabel} · 载波 ${b.carrier} Hz` : `${wLabel} · Carrier ${b.carrier} Hz`);

    const endowEl = $("mmEndowTxt");
    if (endowEl) {
      endowEl.textContent = state.lang === "zh"
        ? `当前已调至 ${hzLabel}（${bandText.split(" · ")[0]}）· 把这档声场带回床头`
        : `Tuned to ${hzLabel} (${bandText.split(" · ")[0]}) · Bring this field to iPhone`;
    }

    const needle = $("freqNeedle");
    if (needle) needle.style.left = Math.max(0, Math.min(100, ((state.beatHz - 1.5) / 40.5) * 100)).toFixed(1) + "%";
    if ($("mockHz")) $("mockHz").textContent = hzLabel;
    if ($("mockBand")) $("mockBand").textContent = bandText;
    if ($("mockCarrier")) $("mockCarrier").textContent = `${b.carrier} Hz`;
    if ($("mockWashTitle")) $("mockWashTitle").textContent = state.lang === "zh" ? `${wLabel} · 轻柔声床` : `${wLabel} · Soft Bed`;
    if ($("mockCardMeta")) $("mockCardMeta").textContent = `${state.beatHz.toFixed(1)} Hz · 1080×1350 PNG`;
    if ($("postcardHz")) $("postcardHz").textContent = `${state.beatHz.toFixed(1)} Hz`;
    if ($("postcardBand")) $("postcardBand").textContent = state.lang === "zh" ? b.zh : b.en;

    document.querySelectorAll(".band-btn").forEach((btn) => { const s = btn.dataset.band === state.band; btn.setAttribute("aria-selected", String(s)); btn.setAttribute("tabindex", s ? "0" : "-1"); });
    document.querySelectorAll("[data-vizband]").forEach((c) => { c.classList.toggle("active", c.getAttribute("data-vizband") === state.band); });
    document.documentElement.style.setProperty("--accent", activeAccent());
    syncIcons();
    syncWashButtons();
  }

  const iosScreen = $("iosMockScreen");
  function switchMockTab(tab) {
    document.querySelectorAll("[data-mock]").forEach((b) => { const on = b.getAttribute("data-mock") === tab; b.classList.toggle("active", on); b.setAttribute("aria-selected", String(on)); });
    document.querySelectorAll("[data-mock-panel]").forEach((p) => { p.classList.toggle("active", p.getAttribute("data-mock-panel") === tab); });
    document.querySelectorAll("[data-mock-ind]").forEach((s) => { s.classList.toggle("on", s.getAttribute("data-mock-ind") === tab); });
    if (iosScreen) iosScreen.classList.toggle("oled-night", tab === "atelier");
  }
  document.querySelectorAll("[data-mock]").forEach((btn) => { btn.addEventListener("click", () => switchMockTab(btn.getAttribute("data-mock"))); });
  document.querySelectorAll("[data-mock-ind]").forEach((btn) => { btn.addEventListener("click", () => switchMockTab(btn.getAttribute("data-mock-ind"))); });

  document.querySelectorAll("[data-track-hz]").forEach((row) => {
    row.addEventListener("click", () => {
      const freq = parseFloat(row.getAttribute("data-track-hz") || "261.6"), wave = row.getAttribute("data-track-wave") || "sine";
      document.querySelectorAll("[data-track-hz]").forEach((r) => { r.classList.toggle("playing-now", r === row); });
      ensureAudioGraph();
      if (state.ctx && state.ctx.state === "suspended") state.ctx.resume().catch(() => {});
      if (state.ctx && state.master) {
        [1, 1.25, 1.5, 2].forEach((m, idx) => {
          const t = state.ctx.currentTime + idx * 0.11, o = state.ctx.createOscillator(), g = state.ctx.createGain();
          o.type = wave; o.frequency.value = freq * m;
          g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.065 / (idx + 1), t + 0.06); g.gain.exponentialRampToValueAtTime(0.0001, t + 1.35);
          o.connect(g).connect(state.master); o.start(t); o.stop(t + 1.42);
        });
        if (!state.playing) {
          state.master.gain.setTargetAtTime(0.85, state.ctx.currentTime, 0.03);
          setTimeout(() => { if (!state.playing && state.ctx && state.master) state.master.gain.setTargetAtTime(0.0001, state.ctx.currentTime, 0.12); }, 1500);
        }
      }
    });
  });

  function ensureAudioGraph() {
    if (state.ctx) return;
    const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return;
    const ctx = new AC(), master = ctx.createGain(); master.gain.value = 0.0001; master.connect(ctx.destination);
    const panL = ctx.createStereoPanner(); panL.pan.value = -0.92;
    const panR = ctx.createStereoPanner(); panR.pan.value = 0.92;
    const isoGain = ctx.createGain(); isoGain.gain.value = 1.0;
    const oscL = ctx.createOscillator(), oscR = ctx.createOscillator(), toneGain = ctx.createGain(); toneGain.gain.value = 0.14;
    oscL.connect(panL).connect(isoGain); oscR.connect(panR).connect(isoGain); isoGain.connect(toneGain).connect(master);
    const isoLFO = ctx.createOscillator(), isoDepth = ctx.createGain(); isoDepth.gain.value = 0.0; isoLFO.connect(isoDepth).connect(isoGain.gain);
    const bufLen = ctx.sampleRate * 4, buf = ctx.createBuffer(1, bufLen, ctx.sampleRate), data = buf.getChannelData(0);
    let last = 0;
    for (let i = 0; i < bufLen; i++) { const white = Math.random() * 2 - 1; last = (last + 0.04 * white) / 1.04; data[i] = last * 1.8 + white * 0.15; }
    const nSrc = ctx.createBufferSource(); nSrc.buffer = buf; nSrc.loop = true;
    const nFilter = ctx.createBiquadFilter(); nFilter.type = "lowpass";
    const nGain = ctx.createGain(); nSrc.connect(nFilter).connect(nGain).connect(master);
    oscL.start(); oscR.start(); isoLFO.start(); nSrc.start();
    Object.assign(state, { ctx, master, toneGain, oscL, oscR, isoLFO, isoGain: isoDepth, noiseSource: nSrc, noiseFilter: nFilter, noiseGain: nGain });
  }
  function updateAudioParams() {
    if (!state.ctx) return;
    const now = state.ctx.currentTime, b = BANDS[state.band], w = WASHES.find((x) => x.id === state.wash);
    state.oscL.frequency.setTargetAtTime(b.carrier - state.beatHz * 0.5, now, 0.08);
    state.oscR.frequency.setTargetAtTime(b.carrier + state.beatHz * 0.5, now, 0.08);
    state.isoLFO.frequency.setTargetAtTime(state.beatHz, now, 0.08);
    state.toneGain.gain.setTargetAtTime(w.pure ? 0.0 : 0.14, now, 0.08);
    state.isoGain.gain.setTargetAtTime(w.pure ? 0.0 : (state.headphones ? 0.04 : 0.28), now, 0.08);
    state.noiseFilter.frequency.setTargetAtTime(w.cutoff, now, 0.10);
    state.noiseGain.gain.setTargetAtTime(w.gain, now, 0.10);
    state.master.gain.setTargetAtTime(state.playing ? 0.85 : 0.0001, now, 0.08);
  }
  function triggerFrissonBloom(intensity = 0.85) {
    state.burstPhase = 1.0;
    if (!state.ctx) ensureAudioGraph();
    if (state.ctx && state.ctx.state === "suspended") state.ctx.resume().catch(() => {});
    if (state.ctx && state.master) {
      const base = BANDS[state.band].carrier;
      [1.0, 1.5, 2.0, 2.5].forEach((mult, idx) => {
        const t = state.ctx.currentTime + idx * 0.06, o = state.ctx.createOscillator(), g = state.ctx.createGain();
        o.type = "sine"; o.frequency.value = base * mult;
        g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime((0.08 * intensity) / (idx + 1), t + 0.06); g.gain.exponentialRampToValueAtTime(0.0001, t + 1.45);
        o.connect(g).connect(state.master); o.start(t); o.stop(t + 1.52);
      });
      if (!state.playing) {
        state.master.gain.setTargetAtTime(0.85, state.ctx.currentTime, 0.03);
        setTimeout(() => { if (!state.playing && state.ctx && state.master) state.master.gain.setTargetAtTime(0.0001, state.ctx.currentTime, 0.12); }, 1400);
      }
    }
    kickAnimation();
  }
  function startFrissonCharge() {
    if (state.charging) return;
    state.charging = true; state.chargeProgress = 0; updateUI();
    const startTs = performance.now(); clearInterval(state.chargeTimer);
    state.chargeTimer = setInterval(() => {
      if (!state.charging) return;
      const pct = Math.min(1, (performance.now() - startTs) / 900);
      state.chargeProgress = pct; $("frissonFill").style.width = `${Math.round(pct * 100)}%`;
      if (pct >= 1) releaseFrissonCharge(1.0);
    }, 40);
  }
  function releaseFrissonCharge(forced) {
    if (!state.charging) return;
    const pct = forced ?? Math.max(0.55, state.chargeProgress);
    state.charging = false; state.chargeProgress = 0; clearInterval(state.chargeTimer); state.chargeTimer = null;
    $("frissonFill").style.width = "0%"; updateUI(); triggerFrissonBloom(pct);
  }

  /* 6-Ring Chladni Standing-Wave + Orbiting Phase Nodes Canvas */
  const canvas = $("waveCanvas"), cCtx = canvas.getContext("2d");
  let canvasVisible = true, rafId = null;
  function resizeCanvas() {
    const rect = canvas.parentElement.getBoundingClientRect(), dpr = Math.min(2, window.devicePixelRatio || 1);
    canvas.width = Math.max(1, Math.floor(rect.width * dpr)); canvas.height = Math.max(1, Math.floor(rect.height * dpr));
    cCtx.setTransform(dpr, 0, 0, dpr, 0, 0); drawFrame(performance.now());
  }
  function drawFrame(ts) {
    rafId = null;
    const w = canvas.parentElement.clientWidth || 320, h = canvas.parentElement.clientHeight || 280;
    cCtx.clearRect(0, 0, w, h);
    const accent = activeAccent(), b = BANDS[state.band];
    const t = state.playing && !reducedMotion.matches ? ts * 0.001 : 0.0;
    if (state.burstPhase > 0.005) state.burstPhase *= 0.94; else state.burstPhase = 0;
    const cx = w * 0.5, cy = h * 0.45, baseR = Math.min(w, h) * 0.25;
    const speedFactor = 0.55 + Math.min(2.2, state.beatHz / 16);

    for (let ring = 0; ring < 6; ring++) {
      const rBase = baseR + ring * 21 + state.burstPhase * 16;
      const amp = (5.2 - ring * 0.65) * (state.playing ? 1.25 : 0.58) + state.burstPhase * 7.5;
      cCtx.beginPath();
      for (let i = 0; i <= 128; i++) {
        const ang = (i / 128) * Math.PI * 2;
        const r = rBase + Math.sin(ang * b.lobes + t * speedFactor * (0.7 + ring * 0.20)) * amp;
        const x = cx + Math.cos(ang) * r, y = cy + Math.sin(ang) * r;
        if (i === 0) cCtx.moveTo(x, y); else cCtx.lineTo(x, y);
      }
      cCtx.closePath(); cCtx.strokeStyle = accent;
      cCtx.globalAlpha = Math.max(0.05, (state.playing ? 0.44 : 0.22) - ring * 0.055);
      cCtx.lineWidth = ring === 0 ? 2.4 : 1.25; cCtx.stroke();
    }
    cCtx.fillStyle = accent; cCtx.globalAlpha = state.playing ? 0.75 : 0.40;
    for (let n = 0; n < 3; n++) {
      const a = t * (0.6 + n * 0.25) + n * 2.1;
      const nr = baseR + n * 42;
      cCtx.beginPath(); cCtx.arc(cx + Math.cos(a) * nr, cy + Math.sin(a) * nr, 3.2, 0, Math.PI * 2); cCtx.fill();
    }
    cCtx.globalAlpha = 1.0;
    if ((state.playing || state.burstPhase > 0.01) && canvasVisible && !document.hidden && !reducedMotion.matches) kickAnimation();
  }
  function kickAnimation() { if (!rafId && canvasVisible && !document.hidden && !reducedMotion.matches) rafId = requestAnimationFrame(drawFrame); }
  new ResizeObserver(resizeCanvas).observe(canvas.parentElement);

  $("playToggle").addEventListener("click", () => {
    ensureAudioGraph(); if (state.ctx && state.ctx.state === "suspended") state.ctx.resume().catch(() => {});
    state.playing = !state.playing; updateAudioParams(); updateUI(); kickAnimation();
    if (!state.playing) drawFrame(performance.now());
  });
  $("routeToggle").addEventListener("click", () => { state.headphones = !state.headphones; updateAudioParams(); updateUI(); });
  const fBtn = $("frissonBtn");
  fBtn.addEventListener("pointerdown", startFrissonCharge);
  fBtn.addEventListener("pointerup", () => releaseFrissonCharge());
  fBtn.addEventListener("pointerleave", () => { if (state.charging) releaseFrissonCharge(); });
  Array.from($("bandTabs").querySelectorAll(".band-btn")).forEach((btn) => {
    btn.addEventListener("click", () => { state.band = btn.dataset.band; state.beatHz = BANDS[state.band].beat; updateUI(); updateAudioParams(); drawFrame(performance.now()); });
  });

  (() => {
    const panel = $("vesselPanel"); let dragging = false, startX = 0, startHz = 10.0;
    function bandForHz(hz) { return hz < 4 ? "delta" : hz < 8 ? "theta" : hz < 20 ? "alpha" : "gamma"; }
    panel.addEventListener("pointerdown", (e) => {
      const w = WASHES.find((x) => x.id === state.wash); if (w && w.pure) return;
      dragging = true; startX = e.clientX; startHz = state.beatHz; try { panel.setPointerCapture(e.pointerId); } catch (_) {}
    });
    panel.addEventListener("pointermove", (e) => {
      if (!dragging) return;
      const snapped = Math.round(Math.max(1.5, Math.min(42.0, startHz + (e.clientX - startX) * 0.14)) * 2) / 2;
      if (Math.abs(snapped - state.beatHz) >= 0.49) { state.beatHz = snapped; state.band = bandForHz(snapped); updateUI(); updateAudioParams(); drawFrame(performance.now()); }
    });
    panel.addEventListener("pointerup", () => { dragging = false; });
    panel.addEventListener("pointercancel", () => { dragging = false; });
  })();

  $("themeToggle").addEventListener("click", () => {
    state.night = !state.night; try { localStorage.setItem("mosto-theme", state.night ? "dark" : "light"); } catch (_) {}
    if (state.night) document.documentElement.setAttribute("data-theme", "night"); else document.documentElement.removeAttribute("data-theme");
    updateUI(); drawFrame(performance.now());
  });
  $("langToggle").addEventListener("click", () => { state.lang = state.lang === "zh" ? "en" : "zh"; try { localStorage.setItem("mosto-lang", state.lang); } catch (_) {} updateUI(); });

  const siteNav = $("siteNav"), mmReadBar = $("mmReadBar"), mmStickyCta = $("mmStickyCta"), safetySec = $("safety");
  function onScroll() {
    const y = window.scrollY || 0;
    if (siteNav) siteNav.classList.toggle("is-scrolled", y > 18);
    const h = document.documentElement.scrollHeight - window.innerHeight;
    if (mmReadBar && h > 0) mmReadBar.style.width = Math.min(100, (y / h) * 100).toFixed(1) + "%";
    if (mmStickyCta) {
      const nearEnd = safetySec ? safetySec.getBoundingClientRect().top < window.innerHeight - 80 : false;
      mmStickyCta.classList.toggle("show", y > 560 && !nearEnd);
    }
  }
  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();

  document.querySelectorAll("[data-vizband]").forEach((card) => {
    card.addEventListener("click", () => {
      const bk = card.getAttribute("data-vizband"); if (!BANDS[bk]) return;
      state.band = bk; state.beatHz = BANDS[bk].beat; updateUI(); updateAudioParams(); triggerFrissonBloom(0.65); drawFrame(performance.now());
    });
  });

  const humEq = $("humEq"), humReadout = $("humReadout");
  const humHeights = {
    "110": [54, 68, 48, 76, 58, 42, 66, 78, 52, 32, 22],
    "174": [24, 42, 60, 50, 74, 46, 64, 78, 52, 34, 22],
    "220": [18, 34, 50, 64, 56, 72, 68, 82, 60, 44, 28]
  };
  document.querySelectorAll("[data-hum]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const hz = parseFloat(btn.getAttribute("data-hum") || "174");
      const lbl = (state.lang === "en" ? btn.getAttribute("data-humlabel-en") : btn.getAttribute("data-humlabel")) || "";
      document.querySelectorAll("[data-hum]").forEach((b) => { b.classList.toggle("primary", b === btn); });
      if (humReadout) humReadout.textContent = lbl;
      if (humEq) { const arr = humHeights[String(hz)] || humHeights["174"]; humEq.querySelectorAll(".hum-bar").forEach((bar, i) => { bar.style.height = (arr[i] || 30) + "px"; }); }
      ensureAudioGraph(); if (state.ctx && state.ctx.state === "suspended") state.ctx.resume().catch(() => {});
      if (state.ctx && state.master) {
        [1, 1.5].forEach((m, idx) => {
          const t = state.ctx.currentTime + idx * 0.06, o = state.ctx.createOscillator(), g = state.ctx.createGain();
          o.type = "sine"; o.frequency.value = hz * m;
          g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.08 / (idx + 1), t + 0.05); g.gain.exponentialRampToValueAtTime(0.0001, t + 1.25);
          o.connect(g).connect(state.master); o.start(t); o.stop(t + 1.30);
        });
        if (!state.playing) {
          state.master.gain.setTargetAtTime(0.85, state.ctx.currentTime, 0.03);
          setTimeout(() => { if (!state.playing && state.ctx && state.master) state.master.gain.setTargetAtTime(0.0001, state.ctx.currentTime, 0.12); }, 1300);
        }
      }
    });
  });

  const pcFrame = $("postcardFrame"), pcIcon = $("postcardIcon");
  document.querySelectorAll("[data-pcstyle]").forEach((btn) => {
    btn.addEventListener("click", () => {
      state.postcardOled = btn.getAttribute("data-pcstyle") === "oled";
      document.querySelectorAll("[data-pcstyle]").forEach((b) => { b.classList.toggle("primary", b === btn); });
      if (pcFrame) pcFrame.classList.toggle("is-oled", state.postcardOled);
      if (pcIcon) pcIcon.src = state.postcardOled ? "../assets/apps/miemou-dark.png?v=20261130i2" : "../assets/apps/miemou-day.png?v=20261130i2";
    });
  });

  const exportBtn = $("exportPostcardBtn");
  if (exportBtn) {
    exportBtn.addEventListener("click", () => {
      const c = document.createElement("canvas"); c.width = 1080; c.height = 1350;
      const g = c.getContext("2d"), oled = state.postcardOled, b = BANDS[state.band];
      g.fillStyle = oled ? "#000000" : "#F2F6F6"; g.fillRect(0, 0, 1080, 1350);
      g.strokeStyle = oled ? "rgba(242,201,125,0.28)" : "rgba(28,98,97,0.22)"; g.lineWidth = 4;
      for (let r = 0; r < 4; r++) {
        g.beginPath();
        for (let i = 0; i <= 140; i++) {
          const a = (i / 140) * Math.PI * 2, rad = 220 + r * 54 + Math.sin(a * b.lobes) * (16 - r * 3);
          const px = 540 + Math.cos(a) * rad, py = 600 + Math.sin(a) * rad;
          if (i === 0) g.moveTo(px, py); else g.lineTo(px, py);
        }
        g.closePath(); g.stroke();
      }
      g.fillStyle = oled ? "#F2C97D" : "#0A1418"; g.textAlign = "center";
      g.font = "700 32px -apple-system, sans-serif"; g.fillText("MIE & MOU · 咩哞", 540, 140);
      g.font = "800 96px -apple-system, sans-serif"; g.fillText(`${state.beatHz.toFixed(1)} Hz`, 540, 620);
      g.font = "600 38px -apple-system, sans-serif"; g.fillStyle = oled ? "rgba(242,201,125,0.84)" : "#1C6261";
      g.fillText(state.lang === "zh" ? b.zh : b.en, 540, 686);
      g.font = "500 28px -apple-system, sans-serif"; g.fillStyle = oled ? "rgba(242,201,125,0.68)" : "#5D7078";
      g.fillText("静听 25 分钟 · 磨石工坊 Mosto Works", 540, 1210);
      const link = document.createElement("a");
      link.download = `miemou-${state.beatHz.toFixed(1)}hz-${oled ? "oled" : "day"}.png`;
      link.href = c.toDataURL("image/png"); link.click();
      const prev = exportBtn.textContent; exportBtn.textContent = "已离线生成 PNG 样张";
      setTimeout(() => { exportBtn.textContent = prev; }, 2200);
    });
  }

  updateUI();
  resizeCanvas();
})();
