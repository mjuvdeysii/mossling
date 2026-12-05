(function () {
  "use strict";

  function getS(k) { try { return localStorage.getItem(k); } catch (_) { return null; } }
  function setS(k, v) { try { localStorage.setItem(k, v); } catch (_) {} }

  var prefersDark = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches;
  var reducedMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  var isDark = getS("mosto-theme") ? getS("mosto-theme") === "dark" : prefersDark;
  var lang = getS("mosto-lang") === "en" ? "en" : "zh";
  var mossScr = "lamp";
  var kbSoundOn = false;

  var siteNav = document.getElementById("siteNav");
  var heroWrap = document.getElementById("studioHeroWrap");
  var langBtn = document.getElementById("langBtn");
  var themeBtn = document.getElementById("themeBtn");
  var themeBtnLabel = document.getElementById("themeBtnLabel");
  var mossBand = document.getElementById("moss-otto");
  var mossSegBar = document.getElementById("mossSegBar");
  var mossImg = document.getElementById("mossPreviewImg");
  var homeMossEndow = document.getElementById("homeMossEndow");
  var homeKbRescueTxt = document.getElementById("homeKbRescueTxt");
  var homeMmEndowTxt = document.getElementById("homeMmEndowTxt");
  var readBar = document.getElementById("studioReadBar");
  var kbRescueCount = 1;

  /* Mobile 4-Tab Workbench Switcher (<= 767px) */
  function setHomeMobileTab(tabId) {
    if (!tabId) return;
    document.querySelectorAll("[data-hometab]").forEach(function (b) {
      var on = b.getAttribute("data-hometab") === tabId;
      b.classList.toggle("active", on);
      b.setAttribute("aria-selected", on ? "true" : "false");
    });
    document.querySelectorAll("section.home-m-panel").forEach(function (sec) {
      sec.classList.toggle("is-m-active", sec.id === tabId);
    });
    if (tabId === "miemou") {
      requestAnimationFrame(drawMm);
    }
  }
  document.querySelectorAll("[data-hometab]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      setHomeMobileTab(btn.getAttribute("data-hometab"));
    });
  });
  document.querySelectorAll(".plinth-viz[href^='#'], .plinth-play-link[href^='#']").forEach(function (lnk) {
    lnk.addEventListener("click", function () {
      var id = (lnk.getAttribute("href") || "").replace(/^#/, "");
      if (id) setHomeMobileTab(id);
    });
  });

  /* Hero Plinth Reactive Aura */
  document.querySelectorAll("[data-aura-pick]").forEach(function (card) {
    var pick = card.getAttribute("data-aura-pick");
    function setAura() { if (heroWrap && pick) heroWrap.setAttribute("data-aura", pick); }
    card.addEventListener("mouseenter", setAura);
    card.addEventListener("focusin", setAura);
  });

  /* Moss & Otto 4-Screen Live Sync (Visual Tiles + Segmented Bar) */
  function syncMoss() {
    var is3am = mossScr === "lamp";
    if (mossBand) mossBand.classList.toggle("is-3am", is3am);
    if (mossSegBar) mossSegBar.classList.toggle("is-dark", is3am);
    if (homeMossEndow) homeMossEndow.classList.toggle("is-dark", is3am);
    document.querySelectorAll("[data-mscr]").forEach(function (el) {
      el.classList.toggle("active", el.getAttribute("data-mscr") === mossScr);
    });
    if (mossImg) {
      var map = { lamp: "lamp", today: "today", rhythm: "rhythm", foods: "foods", journal: "rhythm", home: "today", storybook: "foods" };
      var key = map[mossScr] || "lamp";
      var nextSrc = "assets/showcase/mossotto/mo-v2-" + key + "-" + (lang === "en" ? "en" : "zh") + ".webp?v=20261203s2";
      if (mossImg.getAttribute("src") !== nextSrc) {
        mossImg.style.opacity = "0.52";
        mossImg.src = nextSrc;
        requestAnimationFrame(function () { mossImg.style.opacity = "1"; });
      }
    }
  }
  document.querySelectorAll("[data-mscr]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      mossScr = btn.getAttribute("data-mscr") || "lamp";
      syncMoss();
    });
  });

  /* Shared Web Audio Engine */
  var ac = null;
  function getAudio() {
    var AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return null;
    if (!ac) ac = new AC();
    if (ac.state === "suspended") ac.resume().catch(function () {});
    return ac;
  }

  function playKeyTick(pitch) {
    if (!kbSoundOn) return;
    try {
      var ctx = getAudio(); if (!ctx) return;
      var now = ctx.currentTime;
      var o = ctx.createOscillator(), g = ctx.createGain();
      o.type = "triangle";
      o.frequency.setValueAtTime(pitch || 340, now);
      o.frequency.exponentialRampToValueAtTime(112, now + 0.032);
      g.gain.setValueAtTime(0.06, now);
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.036);
      o.connect(g).connect(ctx.destination);
      o.start(now); o.stop(now + 0.04);
    } catch (_) {}
  }

  /* Mosto Keyboard Interactive Stage */
  var kbDict = {
    "nihap": ["你好", "你好吗", "你好呀", "按偏 p 自动纠为 o", "Offset p corrected to o"],
    "nihao": ["你好", "你好吗", "你好呀", "全拼毫秒出词", "Instant match"],
    "woxiangg": ["我想", "我想说", "我想去", "多按尾键 g 自动去抖", "Trailing g debounced"],
    "woxiang": ["我想", "我想说", "我想去", "高频联想", "Local prediction"],
    "bzd": ["不知道", "不知情", "标志着", "三键简拼直出", "3-key acronym"],
    "jintina": ["今天", "今天天气", "今晚", "相邻换位自动扶正", "Adjacent swap fixed"],
    "mingtian": ["明天见", "明天", "明天去", "断网整句联想", "Offline phrase"],
    "xiexie": ["谢谢", "谢谢你", "谢谢啦", "全拼匹配", "Instant match"],
    "wanan": ["晚安", "晚安啦", "晚安好梦", "睡前问候", "Evening greeting"]
  };
  var buf = "nihap", committed = "";
  var kbRaw = document.getElementById("kbRaw"), kbNote = document.getElementById("kbNote");
  var kbMostoIcon = document.getElementById("kbMostoIcon"), kbSoundBtn = document.getElementById("kbSoundBtn");
  var kbC1 = document.getElementById("kbC1"), kbC2 = document.getElementById("kbC2"), kbC3 = document.getElementById("kbC3");

  function bounceMosto() {
    if (!kbMostoIcon || reducedMotion) return;
    kbMostoIcon.classList.remove("hop");
    void kbMostoIcon.offsetWidth;
    kbMostoIcon.classList.add("hop");
    setTimeout(function () { kbMostoIcon.classList.remove("hop"); }, 180);
  }
  function highlightKeys(hit, target) {
    document.querySelectorAll(".kcap").forEach(function (k) {
      var ch = k.getAttribute("data-k");
      k.classList.toggle("lit", hit !== "" && ch === hit);
      k.classList.toggle("target-glow", target !== "" && ch === target);
    });
  }
  function syncKb() {
    if (kbRaw) kbRaw.textContent = (committed ? committed + " " : "") + (buf || (lang === "en" ? "Tap keys" : "点击打字"));
    var h = kbDict[buf];
    if (!h && buf) {
      Object.keys(kbDict).some(function (k) { if (k.indexOf(buf) === 0) { h = kbDict[k]; return true; } return false; });
    }
    if (h) {
      if (kbC1) kbC1.textContent = h[0]; if (kbC2) kbC2.textContent = h[1]; if (kbC3) kbC3.textContent = h[2];
      if (kbNote) kbNote.textContent = lang === "en" ? h[4] : h[3];
    } else if (buf) {
      if (kbC1) kbC1.textContent = buf; if (kbC2) kbC2.textContent = "你好"; if (kbC3) kbC3.textContent = "好的";
      if (kbNote) kbNote.textContent = lang === "en" ? "Try nihap / bzd" : "试试 nihap / bzd";
    } else {
      if (kbC1) kbC1.textContent = "你好"; if (kbC2) kbC2.textContent = "谢谢"; if (kbC3) kbC3.textContent = "晚安";
      if (kbNote) kbNote.textContent = lang === "en" ? "Committed" : "已上屏";
    }
  }
  function syncSoundLabel() {
    if (!kbSoundBtn) return;
    kbSoundBtn.setAttribute("aria-pressed", String(kbSoundOn));
    kbSoundBtn.textContent = lang === "en" ? (kbSoundOn ? "Click: On" : "Click: Off") : (kbSoundOn ? "按键轻响：开" : "按键轻响：关");
  }
  if (kbSoundBtn) {
    kbSoundBtn.addEventListener("click", function () {
      kbSoundOn = !kbSoundOn;
      syncSoundLabel();
      if (kbSoundOn) playKeyTick(420);
    });
  }
  document.querySelectorAll(".kcap").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var k = btn.getAttribute("data-k") || "";
      highlightKeys("", "");
      btn.classList.add("lit");
      setTimeout(function () { btn.classList.remove("lit"); }, 160);
      playKeyTick(k === "back" ? 230 : 340 + Math.random() * 40);
      bounceMosto();
      if (k === "back") {
        if (buf.length) buf = buf.slice(0, -1);
        else if (committed.length) committed = committed.slice(0, -1);
      } else {
        if (buf === "nihap" && !committed) buf = "";
        buf = (buf + k).slice(0, 12);
      }
      syncKb();
    });
  });
  function syncRescueLabel() {
    if (!homeKbRescueTxt) return;
    homeKbRescueTxt.textContent = lang === "en"
      ? ("Rescued " + kbRescueCount + " typo" + (kbRescueCount > 1 ? "s" : "") + " on-device · Free install")
      : ("本轮已自动救回 " + kbRescueCount + " 次偏触 · 免费装机");
  }
  function syncMmEndow() {
    if (!homeMmEndowTxt) return;
    homeMmEndowTxt.textContent = lang === "en"
      ? ("Mix: " + curSceneEn + " " + curBeat + " · 6 nature & 28 works")
      : ("当前配方：" + curSceneZh + " " + curBeat + " · 6 种自然声与 28 首室乐");
  }
  [kbC1, kbC2, kbC3].forEach(function (b) {
    if (!b) return;
    b.addEventListener("click", function () {
      if (!b.textContent) return;
      committed = (committed + b.textContent).slice(-14);
      buf = "";
      kbRescueCount += 1;
      syncRescueLabel();
      playKeyTick(520); bounceMosto(); highlightKeys("", ""); syncKb();
    });
  });
  document.querySelectorAll(".kb-preset").forEach(function (btn) {
    btn.addEventListener("click", function () {
      document.querySelectorAll(".kb-preset").forEach(function (x) { x.classList.toggle("active", x === btn); });
      committed = ""; buf = btn.getAttribute("data-p") || "nihap";
      kbRescueCount += 1;
      syncRescueLabel();
      highlightKeys(btn.getAttribute("data-hit") || "", btn.getAttribute("data-target") || "");
      playKeyTick(400); bounceMosto(); syncKb();
    });
  });

  var homeKbDeck = document.getElementById("homeKbDeck");
  document.querySelectorAll("[data-kbskin]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var sk = btn.getAttribute("data-kbskin") || "charcoal";
      if (homeKbDeck) homeKbDeck.setAttribute("data-skin", sk);
      document.querySelectorAll("[data-kbskin]").forEach(function (b) { b.classList.toggle("active", b === btn); });
      var icon = document.getElementById("kbMostoIcon");
      if (icon) icon.src = sk === "ceramic" ? "assets/ip/mosto_day.png?v=20261130i2" : "assets/ip/mosto_night.png?v=20261130i2";
    });
  });

  /* Mie & Mou Multi-Harmonic Standing-Wave + Concentric Ring Canvas */
  var mmCanvas = document.getElementById("mmCanvas");
  var mmCtx = mmCanvas ? mmCanvas.getContext("2d") : null;
  var mmBox = document.getElementById("mmBox");
  var mmHzEl = document.getElementById("mmHz");
  var mmAmberBtn = document.getElementById("mmAmberBtn");
  var curHz = 165, curBeat = "8.5 Hz", curSceneZh = "溪流心流", curSceneEn = "Stream Flow", phase = 0, amp = 0.56, waveRaf = null;

  function drawMm() {
    if (!mmCtx || !mmCanvas) return;
    var w = mmCanvas.width, h = mmCanvas.height;
    mmCtx.clearRect(0, 0, w, h);
    var amber = mmBox && mmBox.classList.contains("amber-night");
    var baseCol = amber ? "242, 201, 125" : (isDark ? "114, 214, 207" : "28, 98, 97");
    var secCol = amber ? "245, 137, 99" : (isDark ? "179, 152, 255" : "198, 80, 46");
    var cyc = curBeat === "2.2 Hz" ? 2.2 : (curBeat === "8.5 Hz" ? 3.8 : 5.4);

    /* Subtle concentric harmonic rings behind waveform */
    var cx = w * 0.5, cy = h * 0.5;
    for (var r = 0; r < 3; r++) {
      mmCtx.strokeStyle = "rgba(" + baseCol + ", " + (0.12 - r * 0.03) + ")";
      mmCtx.lineWidth = 1.6;
      mmCtx.beginPath();
      mmCtx.arc(cx, cy, 78 + r * 54 + amp * 16, 0, Math.PI * 2);
      mmCtx.stroke();
    }

    var layers = [
      { mult: 1.0, phaseOff: 0, alpha: 0.94, width: 3.6, col: baseCol, scale: 1.0 },
      { mult: 1.5, phaseOff: 1.1, alpha: 0.42, width: 2.3, col: secCol, scale: 0.65 },
      { mult: 2.0, phaseOff: 2.2, alpha: 0.22, width: 1.6, col: baseCol, scale: 0.42 }
    ];
    layers.forEach(function (L) {
      mmCtx.strokeStyle = "rgba(" + L.col + ", " + L.alpha + ")";
      mmCtx.lineWidth = L.width;
      mmCtx.beginPath();
      for (var x = 24; x <= w - 24; x += 4) {
        var t = (x - 24) / (w - 48);
        var env = Math.pow(Math.sin(t * Math.PI), 1.55);
        var y = cy + Math.sin(t * Math.PI * 2 * cyc * L.mult + phase * (1 + L.phaseOff * 0.25) + L.phaseOff) * (h * 0.34 * amp * L.scale) * env;
        if (x === 24) mmCtx.moveTo(x, y); else mmCtx.lineTo(x, y);
      }
      mmCtx.stroke();
    });
  }

  function playChime(freq, beatLabel, sZh, sEn) {
    curHz = freq;
    if (beatLabel) curBeat = beatLabel;
    if (sZh) curSceneZh = sZh;
    if (sEn) curSceneEn = sEn;
    amp = 0.96;
    if (mmHzEl) mmHzEl.textContent = curBeat;
    syncMmEndow();
    try {
      var ctx = getAudio();
      if (ctx) {
        var now = ctx.currentTime;
        [1, 1.5, 2].forEach(function (mult, idx) {
          var o = ctx.createOscillator(), g = ctx.createGain();
          o.type = idx === 0 ? "triangle" : "sine"; o.frequency.value = freq * mult;
          g.gain.setValueAtTime(0.0001, now + idx * 0.045);
          g.gain.exponentialRampToValueAtTime(idx === 0 ? 0.085 : 0.04 / idx, now + idx * 0.045 + 0.06);
          g.gain.exponentialRampToValueAtTime(0.0001, now + 1.55);
          o.connect(g).connect(ctx.destination);
          o.start(now + idx * 0.045); o.stop(now + 1.62);
        });
      }
    } catch (_) {}
    if (waveRaf) cancelAnimationFrame(waveRaf);
    if (reducedMotion) { amp = 0.62; drawMm(); return; }
    var frames = 0;
    function anim() {
      phase += 0.075; amp = Math.max(0.56, amp * 0.972);
      drawMm();
      if (++frames < 72) waveRaf = requestAnimationFrame(anim);
      else waveRaf = null;
    }
    anim();
  }

  document.querySelectorAll(".mm-btn").forEach(function (btn) {
    btn.addEventListener("click", function () {
      document.querySelectorAll(".mm-btn").forEach(function (b) { b.classList.toggle("active", b === btn); });
      playChime(
        parseInt(btn.getAttribute("data-hz") || "165", 10),
        btn.getAttribute("data-beat") || "8.5 Hz",
        btn.getAttribute("data-scene-zh") || "溪流心流",
        btn.getAttribute("data-scene-en") || "Stream Flow"
      );
    });
  });

  if (mmAmberBtn && mmBox) {
    mmAmberBtn.addEventListener("click", function () {
      var on = mmBox.classList.toggle("amber-night");
      mmAmberBtn.textContent = lang === "en" ? (on ? "Day Porcelain" : "Amber Night") : (on ? "恢复昼瓷" : "切换琥珀暗屏");
      drawMm();
    });
  }

  /* 4-State Optical Desk Diorama */
  var worldBox = document.getElementById("worldBox");
  var worldCap = document.getElementById("worldCap");
  var worldSegBar = document.getElementById("worldSegBar");
  var tMosto = document.getElementById("trioMosto");
  var lightData = {
    bright: { s: "assets/ip/mosto_day.png?v=20261130i2", darkSeg: false, zh: "亮态 · 晨雾日光", en: "Bright · Morning Light" },
    tilted: { s: "assets/ip/mosto_night.png?v=20261130i2", darkSeg: false, zh: "偏态 · 斜角光束", en: "Tilted · Angled Beam" },
    low: { s: "assets/ip/mosto_day.png?v=20261130i2", darkSeg: true, zh: "低态 · 柔暗暖灯", en: "Low · Dim Bedside" },
    dark: { s: "assets/ip/mosto_night.png?v=20261130i2", darkSeg: true, zh: "月光 · 窗影微光", en: "Moonlit · Window Glow" }
  };
  var curLight = "bright";

  document.querySelectorAll("#worldSegBar [data-light]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      curLight = btn.getAttribute("data-light") || "bright";
      document.querySelectorAll("#worldSegBar [data-light]").forEach(function (b) { b.classList.toggle("active", b === btn); });
      var d = lightData[curLight]; if (!d) return;
      if (worldBox) worldBox.setAttribute("data-light", curLight);
      if (worldSegBar) worldSegBar.classList.toggle("is-dark", Boolean(d.darkSeg));
      if (tMosto) tMosto.src = d.s;
      if (worldCap) worldCap.textContent = lang === "en" ? d.en : d.zh;
    });
  });

  var worldNoteIcon = document.getElementById("worldNoteIcon");
  var worldNoteTitle = document.getElementById("worldNoteTitle");
  var worldNoteDesc = document.getElementById("worldNoteDesc");
  var worldNoteGo = document.getElementById("worldNoteGo");
  var actorData = {
    moss: {
      day: "assets/apps/mossotto-day.png?v=20261130i2",
      dark: "assets/apps/mossotto-dark.png?v=20261130i2",
      tZh: "Moss · 摸索台灯",
      tEn: "Moss · Moss & Otto",
      dZh: "0–3 岁离线蒙氏共玩 · 37 站 46 共玩",
      dEn: "Offline Montessori play for ages 0–3 · 37 stations",
      href: "mossotto.html",
      btnClass: "btn-moss"
    },
    otto: {
      day: "assets/apps/mossotto-day.png?v=20261130i2",
      dark: "assets/apps/mossotto-dark.png?v=20261130i2",
      tZh: "Otto · 3AM 纯黑夜灯",
      tEn: "Otto · 3AM Black Night Lamp",
      dZh: "OLED 纯黑 · 三档暖光 · 一次买断",
      dEn: "OLED black · 3 warm levels · Buy once",
      href: "mossotto.html#lamp-lab",
      btnClass: "btn-moss"
    },
    mosto: {
      day: "assets/apps/keyboard-day.png?v=20261130i2",
      dark: "assets/apps/keyboard-dark.png?v=20261130i2",
      tZh: "Mosto · Mosto键盘",
      tEn: "Mosto · Mosto Keyboard",
      dZh: "国标 8,105 字 · 29.6 万+ 词典 · 免开完全访问",
      dEn: "8,105 std chars · 296k+ words · No Full Access",
      href: "keyboard/",
      btnClass: "btn-kb"
    }
  };
  var curActor = "moss";

  function syncWorldNote() {
    var a = actorData[curActor] || actorData.moss;
    if (worldNoteIcon) {
      worldNoteIcon.setAttribute("data-day", a.day);
      worldNoteIcon.setAttribute("data-dark", a.dark);
      worldNoteIcon.src = isDark ? a.dark : a.day;
    }
    if (worldNoteTitle) worldNoteTitle.textContent = lang === "en" ? a.tEn : a.tZh;
    if (worldNoteDesc) worldNoteDesc.textContent = lang === "en" ? a.dEn : a.dZh;
    if (worldNoteGo) {
      worldNoteGo.setAttribute("href", a.href);
      worldNoteGo.className = "btn " + a.btnClass + " world-note-go";
      worldNoteGo.textContent = lang === "en" ? "Open site →" : "进入官网 →";
    }
    document.querySelectorAll(".diorama-actor").forEach(function (el) {
      el.classList.toggle("is-picked", el.getAttribute("data-actor") === curActor);
    });
  }

  document.querySelectorAll(".diorama-actor").forEach(function (actor) {
    actor.addEventListener("click", function () {
      var id = actor.getAttribute("data-actor");
      if (id && actorData[id]) {
        curActor = id;
        syncWorldNote();
      }
      if (reducedMotion) return;
      actor.classList.remove("boing");
      void actor.offsetWidth;
      actor.classList.add("boing");
      setTimeout(function () { actor.classList.remove("boing"); }, 260);
    });
  });

  /* Theme & Language Sync */
  function applyTheme(dark) {
    isDark = dark; setS("mosto-theme", dark ? "dark" : "light");
    document.documentElement.setAttribute("data-theme", dark ? "dark" : "light");
    if (themeBtnLabel) themeBtnLabel.textContent = lang === "en" ? (dark ? "Day" : "Night") : (dark ? "晨雾" : "月夜");
    document.querySelectorAll(".theme-img").forEach(function (img) {
      var next = dark ? img.getAttribute("data-dark") : img.getAttribute("data-day");
      if (next) img.src = next;
    });
    drawMm();
  }
  function applyLang(next) {
    lang = next === "en" ? "en" : "zh"; setS("mosto-lang", lang);
    document.documentElement.lang = lang === "en" ? "en" : "zh-Hans";
    if (langBtn) langBtn.textContent = lang === "en" ? "中文" : "EN";
    if (themeBtnLabel) themeBtnLabel.textContent = lang === "en" ? (isDark ? "Day" : "Night") : (isDark ? "晨雾" : "月夜");
    document.querySelectorAll("[data-zh][data-en]").forEach(function (el) {
      var t = el.getAttribute(lang === "en" ? "data-en" : "data-zh");
      if (t !== null) el.textContent = t;
    });
    document.querySelectorAll("[data-href-zh][data-href-en]").forEach(function (el) {
      var h = el.getAttribute(lang === "en" ? "data-href-en" : "data-href-zh");
      if (h) el.setAttribute("href", h);
    });
    syncMoss(); syncKb(); syncSoundLabel(); syncRescueLabel(); syncMmEndow(); syncWorldNote();
    if (mmAmberBtn && mmBox) {
      var on = mmBox.classList.contains("amber-night");
      mmAmberBtn.textContent = lang === "en" ? (on ? "Day Porcelain" : "Amber Night") : (on ? "恢复昼瓷" : "切换琥珀暗屏");
    }
    if (worldCap && lightData[curLight]) worldCap.textContent = lang === "en" ? lightData[curLight].en : lightData[curLight].zh;
  }

  if (themeBtn) themeBtn.addEventListener("click", function () { applyTheme(!isDark); });
  if (langBtn) langBtn.addEventListener("click", function () { applyLang(lang === "zh" ? "en" : "zh"); });

  function onScroll() {
    var y = window.scrollY || 0;
    if (siteNav) siteNav.classList.toggle("is-scrolled", y > 18);
    if (readBar) {
      var h = document.documentElement.scrollHeight - window.innerHeight;
      if (h > 0) readBar.style.width = Math.min(100, (y / h) * 100).toFixed(1) + "%";
    }
  }
  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();

  /* Mobile Hero Plinth Pagination Dots */
  var plinthEl = document.querySelector(".studio-plinth");
  var plinthDotsWrap = document.getElementById("plinthDots");
  if (plinthEl && plinthDotsWrap) {
    var plinthCards = Array.prototype.slice.call(plinthEl.querySelectorAll(".plinth-card"));
    var plinthDots = Array.prototype.slice.call(plinthDotsWrap.querySelectorAll("button"));
    var plinthRaf = 0;
    function syncPlinthDots() {
      plinthRaf = 0;
      if (!plinthCards.length) return;
      var box = plinthEl.getBoundingClientRect();
      var mid = box.left + box.width / 2;
      var bestIdx = 0, bestDist = Infinity;
      for (var i = 0; i < plinthCards.length; i++) {
        var r = plinthCards[i].getBoundingClientRect();
        var d = Math.abs((r.left + r.width / 2) - mid);
        if (d < bestDist) { bestDist = d; bestIdx = i; }
      }
      plinthDots.forEach(function (dot, idx) { dot.classList.toggle("active", idx === bestIdx); });
    }
    plinthEl.addEventListener("scroll", function () {
      if (!plinthRaf) plinthRaf = window.requestAnimationFrame(syncPlinthDots);
    }, { passive: true });
    plinthDots.forEach(function (dot, idx) {
      dot.addEventListener("click", function () {
        var card = plinthCards[idx];
        if (!card) return;
        var box = plinthEl.getBoundingClientRect();
        var r = card.getBoundingClientRect();
        var delta = (r.left + r.width / 2) - (box.left + box.width / 2);
        plinthEl.scrollBy({ left: delta, behavior: reducedMotion ? "auto" : "smooth" });
        plinthDots.forEach(function (d, j) { d.classList.toggle("active", j === idx); });
      });
    });
  }

  applyTheme(isDark);
  applyLang(lang);
  syncMoss();
  drawMm();
})();
