(function () {
  "use strict";

  var CHAPTERS = [
    { night: false, screens: [{ id: "home", zh: "今日首页", en: "Today" }, { id: "play", zh: "46 场共玩", en: "46 Plays" }, { id: "toybox", zh: "5 间玩具盒", en: "Toybox" }] },
    { night: false, screens: [{ id: "journal", zh: "照护中枢", en: "Care Hub" }, { id: "rhythm", zh: "24h 节律盘", en: "24h Dial" }, { id: "foods", zh: "60 种辅食", en: "60 Foods" }] },
    { night: true, screens: [{ id: "lamp", zh: "3AM 床头夜灯", en: "3 AM Lamp" }, { id: "journal", zh: "夜间速记", en: "Night Log" }] },
    { night: false, screens: [{ id: "storybook", zh: "第一次与绘本", en: "Storybook" }, { id: "journey", zh: "37 站与曲线", en: "WHO Curves" }, { id: "capsules", zh: "时光胶囊", en: "Capsules" }, { id: "studio", zh: "隐私与备份", en: "Backup" }] }
  ];

  function getS(k) { try { return localStorage.getItem(k); } catch (_) { return null; } }
  function setS(k, v) { try { localStorage.setItem(k, v); } catch (_) {} }

  var prefersDark = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches;
  var isDark = getS("mosto-theme") ? getS("mosto-theme") === "dark" : prefersDark;
  var lang = getS("mosto-lang") === "en" ? "en" : "zh";
  var activeStep = 0;
  var activeSub = 0;

  var siteNav = document.getElementById("siteNav");
  var langBtn = document.getElementById("langBtn");
  var themeBtn = document.getElementById("themeBtn");
  var themeBtnLabel = document.getElementById("themeBtnLabel");
  var storyBand = document.getElementById("story");
  var storyImg = document.getElementById("storyImg");
  var subScreens = document.getElementById("subScreens");
  var copyBtn = document.getElementById("copyNameBtn");
  var careEndowTxt = document.getElementById("careEndowTxt");

  /* Shared Web Audio Context */
  var audioCtx = null;
  function getAudio() {
    var AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return null;
    if (!audioCtx) audioCtx = new AC();
    if (audioCtx.state === "suspended") audioCtx.resume().catch(function () {});
    return audioCtx;
  }

  function updateEndow(zhMsg, enMsg) {
    if (!careEndowTxt) return;
    careEndowTxt.textContent = lang === "en" ? enMsg : zhMsg;
  }

  /* Widget 1: Real Ear-Safe Wooden Xylophone Synthesis + Twinkle Auto-Play */
  var xyloReadout = document.getElementById("xyloReadout");
  var xyloTwinkleBtn = document.getElementById("xyloTwinkleBtn");
  var twinkleTimers = [];

  function playMarimba(freq, barEl, noteName) {
    if (barEl) {
      barEl.classList.remove("hit");
      void barEl.offsetWidth;
      barEl.classList.add("hit");
      setTimeout(function () { barEl.classList.remove("hit"); }, 220);
    }
    if (xyloReadout && noteName) {
      xyloReadout.textContent = lang === "en" ? ("Played " + noteName) : ("轻敲音阶：" + noteName);
    }
    try {
      var ctx = getAudio();
      if (!ctx) return;
      var now = ctx.currentTime;
      var o1 = ctx.createOscillator(), o2 = ctx.createOscillator(), g = ctx.createGain();
      o1.type = "sine"; o1.frequency.setValueAtTime(freq, now);
      o2.type = "triangle"; o2.frequency.setValueAtTime(freq * 4, now);
      var g2 = ctx.createGain();
      g2.gain.setValueAtTime(0.05, now);
      g2.gain.exponentialRampToValueAtTime(0.0001, now + 0.09);
      g.gain.setValueAtTime(0.0001, now);
      g.gain.linearRampToValueAtTime(0.18, now + 0.008);
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.72);
      o1.connect(g);
      o2.connect(g2).connect(g);
      g.connect(ctx.destination);
      o1.start(now); o2.start(now);
      o1.stop(now + 0.75); o2.stop(now + 0.12);
    } catch (_) {}
  }

  var xyloBars = Array.prototype.slice.call(document.querySelectorAll(".xylo-bar"));
  xyloBars.forEach(function (bar) {
    bar.addEventListener("click", function () {
      var freq = parseFloat(bar.getAttribute("data-note") || "261.63");
      var nname = bar.getAttribute("data-nname") || "1 Do";
      playMarimba(freq, bar, nname);
      updateEndow("刚敲响了护耳木琴 · App 内置木琴/八音盒/手影等 5 间玩具盒", "Played the ear-safe xylophone · 5 sensory toys inside the app");
    });
  });

  if (xyloTwinkleBtn) {
    var melody = [
      { idx: 7, t: 0 }, { idx: 7, t: 280 }, { idx: 3, t: 560 }, { idx: 3, t: 840 },
      { idx: 2, t: 1120 }, { idx: 2, t: 1400 }, { idx: 3, t: 1680 }
    ];
    xyloTwinkleBtn.addEventListener("click", function () {
      twinkleTimers.forEach(clearTimeout);
      twinkleTimers = [];
      melody.forEach(function (step) {
        var id = setTimeout(function () {
          var bar = xyloBars[step.idx];
          if (bar) playMarimba(parseFloat(bar.getAttribute("data-note") || "261.63"), bar, bar.getAttribute("data-nname"));
        }, step.t);
        twinkleTimers.push(id);
      });
      updateEndow("正在自动演奏《小星星》 · iPhone 真机还支持跟光弹与八音盒音色", "Playing Twinkle Star · Full app includes light-guided notes & music box");
    });
  }

  /* Widget 2: Live Care KPI + 7-Day Concentric Rhythm Dial */
  var feedMl = 130;
  var diaperCnt = 2;
  var activeRFilter = "all";
  var kpiFeed = document.getElementById("kpiFeed");
  var kpiDiaper = document.getElementById("kpiDiaper");
  var kpiFeedVal = document.getElementById("kpiFeedVal");
  var kpiDiaperVal = document.getElementById("kpiDiaperVal");
  var dialSummaryBadge = document.getElementById("dialSummaryBadge");
  var dialCenterVal = document.getElementById("dialCenterVal");
  var dialCenterSub = document.getElementById("dialCenterSub");
  var grpSleep = document.getElementById("dialGroupSleep");
  var grpFeed = document.getElementById("dialGroupFeed");
  var grpPlay = document.getElementById("dialGroupPlay");
  var liveFeedDot = document.getElementById("liveFeedDot");

  function syncRhythmDial() {
    var meta = {
      all: { zhV: "近 7 天", enV: "7 Days", zhS: "最长一觉 6.7h", enS: "Longest 6.7h", zhB: "日均睡 12.0h", enB: "12.0h/day" },
      sleep: { zhV: "12.0h", enV: "12.0h", zhS: "常约 22:00 入睡", enS: "Bed ~22:00", zhB: "睡眠弧段", enB: "Sleep Arcs" },
      feed: { zhV: feedMl + " ml", enV: feedMl + " ml", zhS: "日均喂 3.7 次", enS: "3.7 feeds/day", zhB: "喂奶珠", enB: "Feed Dots" },
      play: { zhV: "46 场", enV: "46 Plays", zhS: "0–36 月手边共玩", enS: "0–36m plays", zhB: "感官共玩", enB: "Play Log" }
    }[activeRFilter];
    if (grpSleep) grpSleep.setAttribute("opacity", (activeRFilter === "all" || activeRFilter === "sleep") ? "1" : "0.14");
    if (grpFeed) grpFeed.setAttribute("opacity", (activeRFilter === "all" || activeRFilter === "feed") ? "1" : "0.14");
    if (grpPlay) grpPlay.setAttribute("opacity", (activeRFilter === "all" || activeRFilter === "play") ? "1" : "0.14");
    if (dialCenterVal) dialCenterVal.textContent = lang === "en" ? meta.enV : meta.zhV;
    if (dialCenterSub) dialCenterSub.textContent = lang === "en" ? meta.enS : meta.zhS;
    if (dialSummaryBadge) dialSummaryBadge.textContent = lang === "en" ? meta.enB : meta.zhB;
    if (kpiFeedVal) kpiFeedVal.textContent = feedMl + " ml";
    if (kpiDiaperVal) kpiDiaperVal.textContent = lang === "en" ? (diaperCnt + " pcs") : (diaperCnt + " 片");
  }

  document.querySelectorAll("[data-rfilter]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      activeRFilter = btn.getAttribute("data-rfilter") || "all";
      document.querySelectorAll("[data-rfilter]").forEach(function (b) { b.classList.toggle("active", b === btn); });
      syncRhythmDial();
    });
  });

  function popTile(el) {
    if (!el) return;
    el.classList.remove("pop");
    void el.offsetWidth;
    el.classList.add("pop");
    setTimeout(function () { el.classList.remove("pop"); }, 220);
  }

  var quickFeedBtn = document.getElementById("quickFeedBtn");
  if (quickFeedBtn) {
    quickFeedBtn.addEventListener("click", function () {
      feedMl = feedMl >= 300 ? 130 : feedMl + 30;
      if (liveFeedDot) liveFeedDot.setAttribute("r", "5");
      popTile(kpiFeed);
      syncRhythmDial();
      updateEndow("已随手记下瓶喂 " + feedMl + " ml · 真机支持灵动岛与锁屏 1 秒速记", "Logged " + feedMl + " ml bottle · Live Activities 1-tap logging on iPhone");
    });
  }

  var quickDiaperBtn = document.getElementById("quickDiaperBtn");
  if (quickDiaperBtn) {
    quickDiaperBtn.addEventListener("click", function () {
      diaperCnt = diaperCnt >= 12 ? 1 : diaperCnt + 1;
      popTile(kpiDiaper);
      syncRhythmDial();
      updateEndow("已记下今日第 " + diaperCnt + " 片尿布 · 所有记录均纯本机加密留存", "Logged diaper #" + diaperCnt + " · Stored 100% locally on your iPhone");
    });
  }

  /* Widget 3: 3AM White Glare vs Otto OLED Draggable Split Curtain */
  var baRange = document.getElementById("baRange");
  var baBefore = document.getElementById("baBefore");
  var baKnob = document.getElementById("baKnob");

  function setSplit(pct) {
    var v = Math.max(8, Math.min(92, pct));
    if (baBefore) baBefore.style.width = v + "%";
    if (baKnob) baKnob.style.left = v + "%";
    if (baRange) baRange.value = String(v);
  }
  if (baRange) {
    baRange.addEventListener("input", function () {
      var v = parseInt(baRange.value || "48", 10);
      setSplit(v);
      document.querySelectorAll("[data-ba]").forEach(function (b) { b.classList.remove("active"); });
      updateEndow("凌晨 3 点告别刺眼白屏 · Otto 纯黑夜灯保护宝宝与大人褪黑素", "Zero 3 AM glare · Pure-black OLED protects melatonin for baby & parent");
    });
  }
  document.querySelectorAll("[data-ba]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var v = parseInt(btn.getAttribute("data-ba") || "48", 10);
      setSplit(v);
      document.querySelectorAll("[data-ba]").forEach(function (b) { b.classList.toggle("active", b === btn); });
      updateEndow("已切换 3AM 护眼对比 · 真机夜间 00:00–05:00 自动沉入纯黑", "Switched 3 AM comparison · App automatically activates pure-black OLED 00:00–05:00");
    });
  });

  /* Section 2: 11-Screen Bilingual Clock-Phase Showcase */
  function renderStory() {
    var ch = CHAPTERS[activeStep] || CHAPTERS[0];
    if (activeSub >= ch.screens.length) activeSub = 0;
    var sc = ch.screens[activeSub];
    document.querySelectorAll(".story-step").forEach(function (el, idx) {
      el.classList.toggle("active", idx === activeStep);
      el.setAttribute("aria-selected", idx === activeStep ? "true" : "false");
    });
    if (storyBand) storyBand.classList.toggle("is-night-stage", Boolean(ch.night));
    if (storyImg) {
      var src = "assets/screens/scr-" + sc.id + "-" + (lang === "en" ? "en" : "zh") + ".jpg";
      if (storyImg.getAttribute("src") !== src) {
        storyImg.style.opacity = "0.52";
        storyImg.src = src;
        requestAnimationFrame(function () { storyImg.style.opacity = "1"; });
      }
    }
    if (subScreens) {
      subScreens.replaceChildren();
      ch.screens.forEach(function (item, idx) {
        var b = document.createElement("button");
        b.type = "button";
        b.className = "sub-pill" + (idx === activeSub ? " active" : "");
        b.textContent = lang === "en" ? item.en : item.zh;
        b.addEventListener("click", function () { activeSub = idx; renderStory(); });
        subScreens.appendChild(b);
      });
    }
  }
  document.querySelectorAll(".story-step").forEach(function (btn) {
    btn.addEventListener("click", function () {
      activeStep = parseInt(btn.getAttribute("data-step") || "0", 10);
      activeSub = 0;
      renderStory();
    });
  });

  /* Section 3: App-Faithful Otto 3AM Console + 2-Layer Web Audio Mixer */
  var lampStage = document.getElementById("lamp-lab");
  var dimRange = document.getElementById("dimRange");
  var dimVal = document.getElementById("dimVal");
  var orbBtn = document.getElementById("orbBtn");
  var bpmReadout = document.getElementById("bpmReadout");
  var audioBtn = document.getElementById("audioBtn");
  var audioBtnTxt = document.getElementById("audioBtnTxt");
  var audioViz = document.getElementById("audioViz");
  var mixerActiveText = document.getElementById("mixerActiveText");
  var sleepWatch = document.getElementById("sleepWatch");

  var TINTS = {
    amber: { glow: "rgba(245, 184, 65, 0.30)", ring: "rgba(245, 184, 65, 0.65)" },
    candle: { glow: "rgba(229, 98, 56, 0.32)", ring: "rgba(229, 98, 56, 0.68)" },
    peach: { glow: "rgba(255, 198, 160, 0.28)", ring: "rgba(255, 198, 160, 0.62)" }
  };
  var SOUND_CFG = {
    rain: { zh: "雨落纸窗", en: "Paper Rain", type: "noise", freq: 680, gain: 0.14 },
    wind: { zh: "草坡微风", en: "Meadow Wind", type: "noise", freq: 420, gain: 0.13 },
    heart: { zh: "温暖心跳", en: "Heartbeat", type: "pulse", freq: 72, gain: 0.14 },
    lullaby: { zh: "木琴摇篮", en: "Lullaby", type: "chime", freq: 261.63, gain: 0.08 },
    shush: { zh: "轻声嘘拍", en: "Gentle Shush", type: "noise", freq: 1120, gain: 0.09 },
    tide: { zh: "暖海潮汐", en: "Warm Tide", type: "noise", freq: 290, gain: 0.16 }
  };

  var selectedSounds = ["rain", "lullaby"];
  var bpm = 60;
  var taps = [];
  var isPlaying = false;
  var activeNodes = [];
  var chimeTimer = null;
  var watchSec = 0;
  var watchInterval = null;

  function syncMixerUI() {
    document.querySelectorAll(".mix-pad").forEach(function (pad) {
      var id = pad.getAttribute("data-sound");
      var on = selectedSounds.indexOf(id) !== -1;
      pad.classList.toggle("active", on);
      var badge = pad.querySelector(".mix-badge");
      if (badge) badge.textContent = on ? "ON" : "+";
    });
    if (mixerActiveText) {
      mixerActiveText.textContent = selectedSounds.map(function (id) {
        var c = SOUND_CFG[id];
        return c ? (lang === "en" ? c.en : c.zh) : id;
      }).join(" + ");
    }
  }

  function stopAudioNodes() {
    if (chimeTimer) { clearInterval(chimeTimer); chimeTimer = null; }
    activeNodes.forEach(function (n) { try { if (n.stop) n.stop(); n.disconnect(); } catch (_) {} });
    activeNodes = [];
  }

  function buildAudioLayers() {
    stopAudioNodes();
    if (!isPlaying) return;
    try {
      var ctx = getAudio();
      if (!ctx) return;
      selectedSounds.forEach(function (id) {
        var cfg = SOUND_CFG[id];
        if (!cfg) return;
        if (cfg.type === "noise") {
          var buf = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
          var data = buf.getChannelData(0), last = 0;
          for (var i = 0; i < data.length; i++) {
            var w = Math.random() * 2 - 1;
            data[i] = (last + 0.03 * w) / 1.03;
            last = data[i];
            data[i] *= 2.8;
          }
          var src = ctx.createBufferSource(); src.buffer = buf; src.loop = true;
          var flt = ctx.createBiquadFilter(); flt.type = "lowpass"; flt.frequency.value = cfg.freq;
          var g = ctx.createGain(); g.gain.value = cfg.gain;
          src.connect(flt).connect(g).connect(ctx.destination);
          src.start();
          activeNodes.push(src, flt, g);
        } else if (cfg.type === "pulse") {
          var o = ctx.createOscillator(), lfo = ctx.createOscillator(), lg = ctx.createGain(), g2 = ctx.createGain();
          o.type = "sine"; o.frequency.value = cfg.freq;
          lfo.type = "sine"; lfo.frequency.value = bpm / 60;
          lg.gain.value = 0.08; g2.gain.value = 0.09;
          lfo.connect(lg).connect(g2.gain);
          o.connect(g2).connect(ctx.destination);
          o.start(); lfo.start();
          activeNodes.push(o, lfo, lg, g2);
        } else if (cfg.type === "chime") {
          var notes = [261.63, 329.63, 392.0, 329.63];
          var step = 0;
          function tickNote() {
            if (!isPlaying) return;
            var now = ctx.currentTime, o3 = ctx.createOscillator(), g3 = ctx.createGain();
            o3.type = "sine"; o3.frequency.value = notes[step % notes.length]; step++;
            g3.gain.setValueAtTime(0.0001, now);
            g3.gain.exponentialRampToValueAtTime(cfg.gain, now + 0.05);
            g3.gain.exponentialRampToValueAtTime(0.0001, now + 1.4);
            o3.connect(g3).connect(ctx.destination);
            o3.start(now); o3.stop(now + 1.45);
          }
          tickNote();
          chimeTimer = setInterval(tickNote, 1600);
        }
      });
    } catch (_) {}
  }

  function updateSleepWatch() {
    if (!sleepWatch) return;
    var mm = String(Math.floor(watchSec / 60)).padStart(2, "0");
    var ss = String(watchSec % 60).padStart(2, "0");
    sleepWatch.textContent = (lang === "en" ? "Sleep " : "安睡计时 ") + mm + ":" + ss;
  }

  function syncAudioBtn() {
    if (!audioBtn || !audioBtnTxt) return;
    audioBtn.classList.toggle("playing", isPlaying);
    if (audioViz) audioViz.classList.toggle("playing", isPlaying);
    audioBtnTxt.textContent = lang === "en"
      ? (isPlaying ? "Stop 2-Layer Mix" : "Preview 2-Layer Mix")
      : (isPlaying ? "停止双层声景" : "开启双层声景试听");
  }

  document.querySelectorAll("[data-tint]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var t = TINTS[btn.getAttribute("data-tint") || "amber"];
      document.querySelectorAll("[data-tint]").forEach(function (b) { b.classList.toggle("active", b === btn); });
      if (lampStage && t) {
        lampStage.style.setProperty("--lamp-glow", t.glow);
        lampStage.style.setProperty("--lamp-ring", t.ring);
      }
    });
  });

  if (dimRange) {
    dimRange.addEventListener("input", function () {
      var v = parseInt(dimRange.value || "72", 10);
      if (dimVal) dimVal.textContent = v + "%";
      if (lampStage) lampStage.style.setProperty("--lamp-dim", (v / 100).toFixed(2));
    });
  }

  function setBpm(next) {
    bpm = Math.max(40, Math.min(84, Math.round(next)));
    if (bpmReadout) bpmReadout.textContent = bpm + " BPM";
    if (lampStage) lampStage.style.setProperty("--bpm-period", (60 / bpm).toFixed(2) + "s");
  }

  if (orbBtn) {
    orbBtn.addEventListener("click", function () {
      var now = performance.now();
      taps.push(now);
      if (taps.length > 5) taps.shift();
      if (taps.length >= 2) {
        var diffs = [];
        for (var i = 1; i < taps.length; i++) {
          var d = taps[i] - taps[i - 1];
          if (d > 420 && d < 2000) diffs.push(d);
        }
        if (diffs.length) {
          var avg = diffs.reduce(function (a, b) { return a + b; }, 0) / diffs.length;
          setBpm(60000 / avg);
        }
      }
      playMarimba(196, null, null);
    });
  }

  document.querySelectorAll(".mix-pad").forEach(function (pad) {
    pad.addEventListener("click", function () {
      var id = pad.getAttribute("data-sound");
      var idx = selectedSounds.indexOf(id);
      if (idx !== -1) {
        if (selectedSounds.length > 1) selectedSounds.splice(idx, 1);
      } else {
        if (selectedSounds.length >= 2) selectedSounds.shift();
        selectedSounds.push(id);
      }
      syncMixerUI();
      if (isPlaying) buildAudioLayers();
    });
  });

  if (audioBtn) {
    audioBtn.addEventListener("click", function () {
      isPlaying = !isPlaying;
      if (isPlaying) {
        buildAudioLayers();
        if (!watchInterval) {
          watchInterval = setInterval(function () { watchSec++; updateSleepWatch(); }, 1000);
        }
      } else {
        stopAudioNodes();
        if (watchInterval) { clearInterval(watchInterval); watchInterval = null; }
      }
      syncAudioBtn();
    });
  }

  /* Section 4: Loss-Aversion Savings Calculator */
  var costSlider = document.getElementById("costSlider");
  var costMonthsLabel = document.getElementById("costMonthsLabel");
  var subCostVal = document.getElementById("subCostVal");
  var subCostBar = document.getElementById("subCostBar");
  var saveBig = document.getElementById("saveBig");
  var saveLead = document.getElementById("saveLead");

  function syncCost() {
    if (!costSlider) return;
    var m = parseInt(costSlider.value || "36", 10);
    var totalCny = m * 25;
    var saveCny = Math.max(82, totalCny - 68);
    var totalUsd = m * 5;
    var saveUsd = Math.max(20, totalUsd - 10);
    if (costMonthsLabel) costMonthsLabel.textContent = lang === "en" ? (m + " Months") : (m + " 个月" + (m === 36 ? "（0–3 岁）" : ""));
    if (subCostVal) subCostVal.textContent = lang === "en" ? ("~$" + totalUsd + " · Locks on cancel") : ("约 ¥" + totalCny + " · 停续即锁回忆");
    if (saveLead) saveLead.textContent = lang === "en" ? (m + "-month estimated savings") : (m + " 个月累计帮你少花约");
    if (saveBig) saveBig.textContent = lang === "en" ? ("$" + saveUsd + "+") : ("¥" + saveCny + "+");
    if (subCostBar) subCostBar.style.width = Math.max(22, Math.round((m / 36) * 100)) + "%";
  }
  if (costSlider) costSlider.addEventListener("input", syncCost);

  /* One-Tap Copy App Store Search Term */
  if (copyBtn) {
    copyBtn.addEventListener("click", function () {
      var phrase = lang === "en" ? "Moss & Otto" : "摸索台灯";
      function markCopied() {
        copyBtn.textContent = lang === "en" ? "Copied: Moss & Otto" : "已复制「摸索台灯」，去 App Store 粘贴搜索";
        setTimeout(function () {
          copyBtn.textContent = lang === "en" ? "Copy Moss & Otto for App Store" : "复制「摸索台灯」去 App Store 搜索";
        }, 2600);
      }
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(phrase).then(markCopied).catch(markCopied);
      } else {
        markCopied();
      }
    });
  }

  /* Theme & Bilingual Sync */
  function applyTheme(dark) {
    isDark = dark;
    setS("mosto-theme", dark ? "dark" : "light");
    document.documentElement.setAttribute("data-theme", dark ? "dark" : "light");
    if (themeBtnLabel) themeBtnLabel.textContent = lang === "en" ? (dark ? "Day" : "Night") : (dark ? "晨雾" : "月夜");
    document.querySelectorAll(".theme-img").forEach(function (img) {
      var next = dark ? img.getAttribute("data-dark") : img.getAttribute("data-day");
      if (next) img.src = next;
    });
  }

  function applyLang(next) {
    lang = next === "en" ? "en" : "zh";
    setS("mosto-lang", lang);
    document.documentElement.lang = lang === "en" ? "en" : "zh-Hans";
    if (langBtn) langBtn.textContent = lang === "en" ? "中文" : "EN";
    if (themeBtnLabel) themeBtnLabel.textContent = lang === "en" ? (isDark ? "Day" : "Night") : (isDark ? "晨雾" : "月夜");
    document.querySelectorAll("[data-zh][data-en]").forEach(function (el) {
      var t = el.getAttribute(lang === "en" ? "data-en" : "data-zh");
      if (t !== null) el.textContent = t;
    });
    document.querySelectorAll(".lang-img").forEach(function (img) {
      var s = img.getAttribute(lang === "en" ? "data-en-src" : "data-zh-src");
      if (s) img.src = s;
    });
    renderStory();
    syncRhythmDial();
    syncMixerUI();
    syncAudioBtn();
    updateSleepWatch();
    syncCost();
  }

  if (themeBtn) themeBtn.addEventListener("click", function () { applyTheme(!isDark); });
  if (langBtn) langBtn.addEventListener("click", function () { applyLang(lang === "zh" ? "en" : "zh"); });

  var readBar = document.getElementById("readBar");
  var stickyCta = document.getElementById("stickyCta");
  var dlSec = document.getElementById("download");
  function onScroll() {
    var y = window.scrollY || 0;
    if (siteNav) siteNav.classList.toggle("is-scrolled", y > 18);
    if (readBar) {
      var h = document.documentElement.scrollHeight - window.innerHeight;
      if (h > 0) readBar.style.width = Math.min(100, (y / h) * 100).toFixed(1) + "%";
    }
    if (stickyCta) {
      var nearDl = dlSec ? dlSec.getBoundingClientRect().top < window.innerHeight - 80 : false;
      stickyCta.classList.toggle("show", y > 480 && !nearDl);
    }
  }
  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();

  setSplit(48);
  setBpm(60);
  applyTheme(isDark);
  applyLang(lang);
})();
