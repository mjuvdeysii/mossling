(function () {
  "use strict";

  function $id(id) {
    return document.getElementById(id);
  }
  function setText(id, value) {
    var el = $id(id);
    if (el && value !== null && value !== undefined) el.textContent = value;
  }
  function getS(k) {
    try { return localStorage.getItem(k); } catch (_) { return null; }
  }
  function setS(k, v) {
    try { localStorage.setItem(k, v); } catch (_) {}
  }

  var prefersDark = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches;
  var reducedMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  var isDark = getS("mosto-theme") ? getS("mosto-theme") === "dark" : prefersDark;
  var lang = getS("mosto-lang") === "en" ? "en" : "zh";
  var mossTab = "lamp";
  var kbAutoPlayed = false;

  var navLockup = $id("nav-lockup");
  var footerLockup = $id("footer-lockup");
  var themeLabel = $id("theme-label");
  var langLabel = $id("lang-label");
  var themeBtn = $id("theme-btn");
  var langBtn = $id("lang-btn");
  var mossScreen = $id("moss-screen");
  var heroMossThumb = $id("hero-moss-thumb");
  var artPreviewImg = $id("art-preview-img");

  function syncArtPreview() {
    if (!artPreviewImg) return;
    var activeBtn = document.querySelector(".art-toggle-btn.active");
    if (!activeBtn) return;
    var src = activeBtn.getAttribute(lang === "en" ? "data-art-en" : "data-art-zh") || activeBtn.getAttribute("data-art-src");
    if (src) artPreviewImg.src = src;
  }

  function syncMoss() {
    var suffix = lang === "en" ? "en" : "zh";
    if (mossScreen) mossScreen.src = "assets/screens/scr-" + mossTab + "-" + suffix + ".jpg";
    if (heroMossThumb) heroMossThumb.src = "assets/screens/scr-lamp-" + suffix + ".jpg";
    document.querySelectorAll(".screen-thumb img").forEach(function (img) {
      var s = img.getAttribute(lang === "en" ? "data-src-en" : "data-src-zh");
      if (s) img.src = s;
    });
    syncArtPreview();
  }

  function syncThemeText() {
    if (themeLabel) {
      themeLabel.textContent = lang === "en" ? (isDark ? "Day" : "Night") : (isDark ? "晨雾" : "月夜");
    }
    if (themeBtn) themeBtn.setAttribute("aria-pressed", isDark ? "true" : "false");
  }

  function syncAmberText() {
    var amberToggle = $id("amber-toggle");
    var amberLabel = $id("amber-label");
    var miemouStage = $id("miemou-stage");
    if (!amberToggle || !amberLabel || !miemouStage) return;
    var on = miemouStage.classList.contains("amber-mode");
    amberToggle.setAttribute("aria-pressed", on ? "true" : "false");
    amberLabel.textContent = lang === "en"
      ? (on ? "Light Canvas" : "Amber Night")
      : (on ? "恢复浅色画布" : "切换琥珀暗屏");
  }

  function applyTheme(dark) {
    isDark = dark;
    setS("mosto-theme", dark ? "dark" : "light");
    document.documentElement.setAttribute("data-theme", dark ? "dark" : "light");
    var lockup = dark ? "brand/mosto-works-lockup-dark.svg" : "brand/mosto-works-lockup.svg";
    if (navLockup) navLockup.src = lockup;
    if (footerLockup) footerLockup.src = lockup;
    document.querySelectorAll(".theme-img").forEach(function (img) {
      var nextSrc = dark ? img.getAttribute("data-dark") : img.getAttribute("data-day");
      if (nextSrc) img.src = nextSrc;
    });
    syncThemeText();
    drawWave();
  }

  function applyLang(next) {
    lang = next === "en" ? "en" : "zh";
    setS("mosto-lang", lang);
    document.documentElement.lang = lang === "en" ? "en" : "zh-Hans";
    document.querySelectorAll("[data-zh][data-en]").forEach(function (el) {
      var txt = el.getAttribute(lang === "en" ? "data-en" : "data-zh");
      if (txt !== null) el.textContent = txt;
    });
    if (langLabel) langLabel.textContent = lang === "en" ? "中文" : "EN";
    syncMoss();
    syncThemeText();
    syncAmberText();

    var activeKb = document.querySelector(".kb-pill.active");
    if (activeKb) {
      setText("kb-hint-line", activeKb.getAttribute(lang === "en" ? "data-en-note" : "data-zh-note"));
    }
    var activeTone = document.querySelector(".tone-btn.active");
    if (activeTone) {
      setText("tone-note", activeTone.getAttribute(lang === "en" ? "data-en-note" : "data-zh-note"));
    }
    var activeLight = document.querySelector(".light-pill.active");
    if (activeLight) {
      setText("light-caption", activeLight.getAttribute(lang === "en" ? "data-en-cap" : "data-zh-cap"));
    }
  }

  /* Reveal on scroll */
  if (!reducedMotion && "IntersectionObserver" in window) {
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (!entry.isIntersecting) return;
        entry.target.classList.add("in");
        if (entry.target.closest("#keyboard") && !kbAutoPlayed) {
          kbAutoPlayed = true;
          var firstPreset = document.querySelector(".kb-pill.active");
          var keysAttr = firstPreset ? firstPreset.getAttribute("data-keys") : null;
          if (keysAttr) animateKeys(keysAttr.split(","));
        }
        io.unobserve(entry.target);
      });
    }, { threshold: 0.14 });
    document.querySelectorAll(".reveal").forEach(function (el) { io.observe(el); });
  } else {
    document.querySelectorAll(".reveal").forEach(function (el) { el.classList.add("in"); });
  }

  /* On-demand Hero Lantern Cone (auto-sleeps at 0% CPU when pointer stops) */
  var heroBand = $id("hero-band");
  var cone = $id("lantern-cone");
  var targetX = 50, targetY = 34, curX = 50, curY = 34, coneRaf = 0;

  function stepCone() {
    coneRaf = 0;
    if (!cone || document.hidden) return;
    curX += (targetX - curX) * 0.12;
    curY += (targetY - curY) * 0.12;
    cone.style.left = curX.toFixed(2) + "%";
    cone.style.top = curY.toFixed(2) + "%";
    if (Math.abs(targetX - curX) > 0.05 || Math.abs(targetY - curY) > 0.05) {
      coneRaf = requestAnimationFrame(stepCone);
    }
  }

  if (!reducedMotion && heroBand && cone) {
    heroBand.addEventListener("pointermove", function (e) {
      var r = heroBand.getBoundingClientRect();
      if (!r.width || !r.height) return;
      targetX = Math.max(0, Math.min(100, ((e.clientX - r.left) / r.width) * 100));
      targetY = Math.max(0, Math.min(100, ((e.clientY - r.top) / r.height) * 100));
      if (!coneRaf) coneRaf = requestAnimationFrame(stepCone);
    }, { passive: true });
  }

  /* Moss & Otto 4-screen WAI-ARIA tab switcher */
  function selectMossScreen(screenId) {
    if (!screenId) return;
    mossTab = screenId;
    document.querySelectorAll("[data-screen]").forEach(function (b) {
      var on = b.getAttribute("data-screen") === screenId;
      b.classList.toggle("active", on);
      b.setAttribute("aria-selected", on ? "true" : "false");
    });
    document.querySelectorAll("[data-screen-jump]").forEach(function (b) {
      var on = b.getAttribute("data-screen-jump") === screenId;
      b.classList.toggle("active", on);
      b.setAttribute("aria-pressed", on ? "true" : "false");
    });
    syncMoss();
  }

  document.querySelectorAll("[data-screen]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      selectMossScreen(btn.getAttribute("data-screen"));
    });
  });

  document.querySelectorAll("[data-screen-jump]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      selectMossScreen(btn.getAttribute("data-screen-jump"));
    });
  });

  /* Moss & Otto Real iOS Quick Preview Switcher */
  document.querySelectorAll(".art-toggle-btn").forEach(function (btn) {
    btn.addEventListener("click", function () {
      document.querySelectorAll(".art-toggle-btn").forEach(function (b) {
        var on = b === btn;
        b.classList.toggle("active", on);
        b.setAttribute("aria-pressed", on ? "true" : "false");
      });
      syncArtPreview();
    });
  });

  /* Mosto Keyboard real interactive typing + autocorrect */
  var kbDict = {
    "nihap": ["你好", "你好吗", "你好呀", "邻键容错：p 偏按自动校正为 o", "Adjacent-key: p corrected to o"],
    "nihao": ["你好", "你好吗", "你好呀", "全拼直出：本机毫秒级匹配", "Full Pinyin matched locally"],
    "woxiangg": ["我想", "我想说", "我想去", "多按容错：重复尾键 g 自动去抖", "Double-tap g debounced"],
    "woxiang": ["我想", "我想说", "我想去", "全拼整句：高频联想", "Full Pinyin phrase"],
    "xianzai": ["现在", "现在就", "现在开始", "高频整句：断网毫秒出词", "Offline lexicon ranked"],
    "bzd": ["不知道", "不知情", "标志着", "简拼直出：三键联想高频短语", "Initials shorthand"],
    "mingtian": ["明天", "明天见", "明天去", "全拼直出：常用日程短语", "Common phrase locally"],
    "xiexie": ["谢谢", "谢谢你", "谢谢啦", "全拼直出：高频礼貌用语", "Common phrase locally"],
    "wanan": ["晚安", "晚安啦", "晚安好梦", "全拼直出：睡前问候", "Evening greeting"],
    "haode": ["好的", "好的呢", "好地方", "全拼直出：高频回复", "Quick reply"]
  };
  var kbBuffer = "nihap";
  var kbCommitted = "";

  function animateKeys(keys) {
    document.querySelectorAll(".kb-cap").forEach(function (c) { c.classList.remove("lit"); });
    keys.forEach(function (ch, idx) {
      setTimeout(function () {
        var cap = document.querySelector('.kb-cap[data-k="' + ch + '"]');
        if (!cap) return;
        cap.classList.add("lit");
        setTimeout(function () { cap.classList.remove("lit"); }, 260);
      }, reducedMotion ? 0 : idx * 80);
    });
  }

  function updateKbFromBuffer() {
    var rawText = (kbCommitted ? kbCommitted + " " : "") + (kbBuffer || "");
    setText("kb-raw", rawText || (lang === "en" ? "Tap keys..." : "点击键位打字..."));
    var hit = kbDict[kbBuffer];
    if (!hit && kbBuffer) {
      var keys = Object.keys(kbDict);
      for (var i = 0; i < keys.length; i++) {
        if (keys[i].indexOf(kbBuffer) === 0) { hit = kbDict[keys[i]]; break; }
      }
    }
    if (hit) {
      setText("kb-c1", hit[0]);
      setText("kb-c2", hit[1]);
      setText("kb-c3", hit[2]);
      setText("kb-vs-bad", kbBuffer);
      setText("kb-vs-good", hit[0]);
      setText("kb-hint-line", lang === "en" ? hit[4] : hit[3]);
    } else if (kbBuffer) {
      setText("kb-c1", kbBuffer);
      setText("kb-c2", "你好");
      setText("kb-c3", "好的");
      setText("kb-hint-line", lang === "en" ? "Try typing: nihap / bzd / xiexie / wanan" : "试试拼写：nihap / bzd / xiexie / wanan，或点候选词上屏");
    } else {
      setText("kb-c1", "你好");
      setText("kb-c2", "谢谢");
      setText("kb-c3", "晚安");
      setText("kb-hint-line", lang === "en" ? "Committed! Tap more keys or a preset below." : "已上屏！可继续点击字母键或下方词条。");
    }
  }

  document.querySelectorAll(".kb-pill").forEach(function (btn) {
    btn.addEventListener("click", function () {
      document.querySelectorAll(".kb-pill").forEach(function (b) {
        b.classList.remove("active");
        b.setAttribute("aria-pressed", "false");
      });
      btn.classList.add("active");
      btn.setAttribute("aria-pressed", "true");
      var raw = btn.getAttribute("data-raw") || "";
      var c1 = btn.getAttribute("data-c1") || "";
      kbBuffer = raw;
      kbCommitted = "";
      setText("kb-raw", raw);
      setText("kb-c1", c1);
      setText("kb-c2", btn.getAttribute("data-c2") || "");
      setText("kb-c3", btn.getAttribute("data-c3") || "");
      setText("kb-hint-line", btn.getAttribute(lang === "en" ? "data-en-note" : "data-zh-note") || "");
      setText("kb-vs-bad", btn.getAttribute("data-bad") || raw);
      setText("kb-vs-good", c1);
      var keysAttr = btn.getAttribute("data-keys");
      if (keysAttr) animateKeys(keysAttr.split(","));
    });
  });

  ["kb-c1", "kb-c2", "kb-c3"].forEach(function (cid) {
    var cel = $id(cid);
    if (!cel) return;
    cel.addEventListener("click", function () {
      var word = cel.textContent || "";
      if (!word) return;
      kbCommitted = (kbCommitted + word).slice(-12);
      kbBuffer = "";
      updateKbFromBuffer();
    });
  });

  document.querySelectorAll(".kb-cap").forEach(function (btn) {
    btn.addEventListener("click", function () {
      btn.classList.add("lit");
      setTimeout(function () { btn.classList.remove("lit"); }, 180);
      var k = btn.getAttribute("data-k") || "";
      if (k === "back") {
        if (kbBuffer.length > 0) kbBuffer = kbBuffer.slice(0, -1);
        else if (kbCommitted.length > 0) kbCommitted = kbCommitted.slice(0, -1);
      } else {
        if (kbBuffer === "nihap" && !kbCommitted) kbBuffer = "";
        kbBuffer = (kbBuffer + k).slice(0, 12);
      }
      updateKbFromBuffer();
    });
  });

  /* Mie & Mou Viewport-Gated Breathing Wave + Web Audio Chime */
  var canvas = $id("miemou-wave");
  var ctx = canvas ? canvas.getContext("2d") : null;
  var miemouStage = $id("miemou-stage");
  var amberToggle = $id("amber-toggle");
  var hz = 432, energy = 0.34, phase = 0, audioCtx = null;
  var waveInView = false, waveRaf = 0;

  function drawWave() {
    if (!ctx || !canvas) return;
    var w = canvas.width, h = canvas.height;
    ctx.clearRect(0, 0, w, h);
    var isAmber = miemouStage && miemouStage.classList.contains("amber-mode");
    var color = isAmber
      ? "#F2C97D"
      : (getComputedStyle(document.documentElement).getPropertyValue("--miemou").trim() || "#225B58");
    var cycles = hz === 174 ? 2.2 : (hz === 432 ? 3.8 : 5.2);
    var amp = h * 0.34 * energy;

    for (var layer = 0; layer < 2; layer++) {
      ctx.strokeStyle = color;
      ctx.globalAlpha = layer === 0 ? 0.26 : 0.92;
      ctx.lineWidth = layer === 0 ? 1.6 : 2.6;
      ctx.beginPath();
      for (var x = 0; x <= w; x += 2) {
        var t = x / w;
        var env = Math.pow(Math.sin(t * Math.PI), 1.4);
        var mult = layer === 0 ? 1.5 : 1.0;
        var dir = layer === 0 ? -1.2 : 1.0;
        var y = h / 2 + Math.sin(t * Math.PI * 2 * cycles * mult + phase * dir) * amp * (layer === 0 ? 0.6 : 1) * env;
        if (x === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
      }
      ctx.stroke();
    }
    ctx.globalAlpha = 1;
  }

  function tickWave() {
    waveRaf = 0;
    if (reducedMotion || !ctx || !waveInView || document.hidden) return;
    phase += energy > 0.36 ? 0.042 : 0.012;
    if (energy > 0.34) energy = Math.max(0.34, energy * 0.978);
    drawWave();
    waveRaf = requestAnimationFrame(tickWave);
  }

  function startWaveIfVisible() {
    if (!reducedMotion && ctx && waveInView && !document.hidden && !waveRaf) {
      waveRaf = requestAnimationFrame(tickWave);
    }
  }

  if (canvas && "IntersectionObserver" in window) {
    var waveIO = new IntersectionObserver(function (entries) {
      waveInView = Boolean(entries[0] && entries[0].isIntersecting);
      if (waveInView) {
        drawWave();
        startWaveIfVisible();
      } else if (waveRaf) {
        cancelAnimationFrame(waveRaf);
        waveRaf = 0;
      }
    }, { threshold: 0.05 });
    waveIO.observe(canvas);
  } else {
    waveInView = true;
  }

  document.addEventListener("visibilitychange", function () {
    if (document.hidden) {
      if (waveRaf) { cancelAnimationFrame(waveRaf); waveRaf = 0; }
      if (coneRaf) { cancelAnimationFrame(coneRaf); coneRaf = 0; }
    } else {
      startWaveIfVisible();
    }
  });

  function playTone(freq) {
    if (!freq || isNaN(freq)) return;
    hz = freq;
    energy = 1.0;
    setText("tone-readout", freq + " Hz");
    try {
      var AC = window.AudioContext || window.webkitAudioContext;
      if (AC) {
        if (!audioCtx) audioCtx = new AC();
        if (audioCtx.state === "suspended") audioCtx.resume();
        var now = audioCtx.currentTime;
        var o1 = audioCtx.createOscillator(), o2 = audioCtx.createOscillator();
        var g = audioCtx.createGain(), g2 = audioCtx.createGain();
        o1.type = "sine"; o1.frequency.setValueAtTime(freq, now);
        o2.type = "sine"; o2.frequency.setValueAtTime(freq * 2, now);
        g2.gain.setValueAtTime(0.12, now);
        g.gain.setValueAtTime(0.0001, now);
        g.gain.exponentialRampToValueAtTime(0.13, now + 0.06);
        g.gain.exponentialRampToValueAtTime(0.0001, now + 1.5);
        o1.connect(g); o2.connect(g2); g2.connect(g); g.connect(audioCtx.destination);
        o1.start(now); o2.start(now); o1.stop(now + 1.55); o2.stop(now + 1.55);
      }
    } catch (_) {}
    drawWave();
    startWaveIfVisible();
  }

  document.querySelectorAll(".tone-btn").forEach(function (btn) {
    btn.addEventListener("click", function () {
      document.querySelectorAll(".tone-btn").forEach(function (b) {
        b.classList.remove("active");
        b.setAttribute("aria-pressed", "false");
      });
      btn.classList.add("active");
      btn.setAttribute("aria-pressed", "true");
      setText("tone-note", btn.getAttribute(lang === "en" ? "data-en-note" : "data-zh-note") || "");
      playTone(parseInt(btn.getAttribute("data-hz") || "432", 10));
    });
  });

  if (amberToggle && miemouStage) {
    amberToggle.addEventListener("click", function () {
      miemouStage.classList.toggle("amber-mode");
      syncAmberText();
      drawWave();
    });
  }

  /* 4-State Light Architecture Theater with live IP sprite switching */
  var theater = $id("light-theater");
  var trioMossImg = $id("trio-moss-img");
  var trioOttoImg = $id("trio-otto-img");
  var trioMostoImg = $id("trio-mosto-img");
  var lightSprites = {
    bright: { moss: "assets/ip/ip_moss_hop.webp", otto: "assets/ip/ip_otto_glee.webp", mosto: "assets/ip/mosto_day.png" },
    tilted: { moss: "assets/ip/ip_moss_right.webp", otto: "assets/ip/ip_otto_left.webp", mosto: "assets/ip/mosto_night.png" },
    low:    { moss: "assets/ip/ip_moss_idle.webp", otto: "assets/ip/ip_otto_yawn.webp", mosto: "assets/ip/mosto_day.png" },
    dark:   { moss: "assets/ip/ip_moss_sleep.webp", otto: "assets/ip/ip_otto_sleep.webp", mosto: "assets/ip/mosto_night.png" }
  };

  document.querySelectorAll(".light-pill").forEach(function (btn) {
    btn.addEventListener("click", function () {
      document.querySelectorAll(".light-pill").forEach(function (b) {
        b.classList.remove("active");
        b.setAttribute("aria-pressed", "false");
      });
      btn.classList.add("active");
      btn.setAttribute("aria-pressed", "true");
      var st = btn.getAttribute("data-light") || "bright";
      if (theater) theater.setAttribute("data-state", st);
      var sp = lightSprites[st] || lightSprites.bright;
      if (trioMossImg) trioMossImg.src = sp.moss;
      if (trioOttoImg) trioOttoImg.src = sp.otto;
      if (trioMostoImg) trioMostoImg.src = sp.mosto;
      setText("light-caption", btn.getAttribute(lang === "en" ? "data-en-cap" : "data-zh-cap") || "");
    });
  });

  /* Scroll-spy active nav anchoring */
  var navTargets = ["moss-otto", "keyboard", "miemou", "world"];
  var navAnchors = document.querySelectorAll('.nav-links a[href^="#"], .mobile-subnav a[href^="#"]');
  if ("IntersectionObserver" in window && navAnchors.length) {
    var spy = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (!entry.isIntersecting) return;
        var id = "#" + entry.target.id;
        navAnchors.forEach(function (a) {
          a.classList.toggle("active", a.getAttribute("href") === id);
        });
      });
    }, { rootMargin: "-35% 0px -55% 0px" });
    navTargets.forEach(function (id) {
      var sec = $id(id);
      if (sec) spy.observe(sec);
    });
  }

  applyTheme(isDark);
  applyLang(lang);
  drawWave();

  if (themeBtn) themeBtn.addEventListener("click", function () { applyTheme(!isDark); });
  if (langBtn) langBtn.addEventListener("click", function () { applyLang(lang === "en" ? "zh" : "en"); });
})();
