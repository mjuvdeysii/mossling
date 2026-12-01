(function () {
  "use strict";

  function getS(k) { try { return localStorage.getItem(k); } catch (_) { return null; } }
  function setS(k, v) { try { localStorage.setItem(k, v); } catch (_) {} }

  var prefersDark = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches;
  var isDark = getS("mosto-theme") ? getS("mosto-theme") === "dark" : prefersDark;
  var lang = getS("mosto-lang") === "en" ? "en" : "zh";
  var mossScr = "lamp";

  var langBtn = document.getElementById("langBtn");
  var themeBtn = document.getElementById("themeBtn");
  var mossImg = document.getElementById("mossPreviewImg");

  function syncMoss() {
    if (mossImg) mossImg.src = "assets/screens/scr-" + mossScr + "-" + (lang === "en" ? "en" : "zh") + ".jpg";
  }

  document.querySelectorAll("[data-mscr]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      mossScr = btn.getAttribute("data-mscr") || "lamp";
      document.querySelectorAll("[data-mscr]").forEach(function (b) {
        b.classList.toggle("active", b === btn);
      });
      syncMoss();
    });
  });

  /* Real Keyboard Demo */
  var kbDict = {
    "nihap": ["你好", "你好吗", "你好呀", "按偏 p 自动纠为 o"],
    "nihao": ["你好", "你好吗", "你好呀", "全拼毫秒出词"],
    "woxiangg": ["我想", "我想说", "我想去", "多按尾键 g 自动去抖"],
    "woxiang": ["我想", "我想说", "我想去", "全拼高频联想"],
    "bzd": ["不知道", "不知情", "标志着", "三键简拼直出高频词"],
    "mingtian": ["明天见", "明天", "明天去", "断网整句联想"],
    "xiexie": ["谢谢", "谢谢你", "谢谢啦", "全拼高频匹配"],
    "wanan": ["晚安", "晚安啦", "晚安好梦", "睡前问候"]
  };
  var buf = "nihap", committed = "";
  var kbRaw = document.getElementById("kbRaw"), kbNote = document.getElementById("kbNote");
  var kbC1 = document.getElementById("kbC1"), kbC2 = document.getElementById("kbC2"), kbC3 = document.getElementById("kbC3");

  function syncKb() {
    if (kbRaw) kbRaw.textContent = (committed ? committed + " " : "") + (buf || (lang === "en" ? "Tap keys..." : "点击键位打字"));
    var h = kbDict[buf];
    if (!h && buf) {
      Object.keys(kbDict).some(function (k) {
        if (k.indexOf(buf) === 0) { h = kbDict[k]; return true; }
        return false;
      });
    }
    if (h) {
      if (kbC1) kbC1.textContent = h[0];
      if (kbC2) kbC2.textContent = h[1];
      if (kbC3) kbC3.textContent = h[2];
      if (kbNote) kbNote.textContent = h[3];
    } else if (buf) {
      if (kbC1) kbC1.textContent = buf;
      if (kbC2) kbC2.textContent = "你好";
      if (kbC3) kbC3.textContent = "好的";
      if (kbNote) kbNote.textContent = lang === "en" ? "Try nihap / bzd / xiexie" : "试试拼写 nihap / bzd / xiexie，或点候选词上屏";
    } else {
      if (kbC1) kbC1.textContent = "你好";
      if (kbC2) kbC2.textContent = "谢谢";
      if (kbC3) kbC3.textContent = "晚安";
      if (kbNote) kbNote.textContent = lang === "en" ? "Committed! Keep typing." : "已上屏，可继续点字母键或下方词条。";
    }
  }

  document.querySelectorAll(".kcap").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var k = btn.getAttribute("data-k") || "";
      btn.classList.add("lit");
      setTimeout(function () { btn.classList.remove("lit"); }, 180);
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

  [kbC1, kbC2, kbC3].forEach(function (b) {
    if (!b) return;
    b.addEventListener("click", function () {
      if (!b.textContent) return;
      committed = (committed + b.textContent).slice(-12);
      buf = "";
      syncKb();
    });
  });

  document.querySelectorAll(".kb-preset").forEach(function (btn) {
    btn.addEventListener("click", function () {
      document.querySelectorAll(".kb-preset").forEach(function (x) { x.classList.toggle("active", x === btn); });
      committed = "";
      buf = btn.getAttribute("data-p") || "nihap";
      syncKb();
    });
  });

  /* Mie & Mou Live Wave + Web Audio */
  var mmCanvas = document.getElementById("mmCanvas");
  var mmCtx = mmCanvas ? mmCanvas.getContext("2d") : null;
  var mmBox = document.getElementById("mmBox");
  var mmHzEl = document.getElementById("mmHz");
  var mmAmberBtn = document.getElementById("mmAmberBtn");
  var curHz = 432, phase = 0, amp = 0.45, ac = null;

  function drawMm() {
    if (!mmCtx || !mmCanvas) return;
    var w = mmCanvas.width, h = mmCanvas.height;
    mmCtx.clearRect(0, 0, w, h);
    var amber = mmBox && mmBox.classList.contains("amber-night");
    var col = amber ? "#F2C97D" : (isDark ? "#7ECBC5" : "#2B6865");
    var cyc = curHz === 174 ? 2.2 : (curHz === 432 ? 3.8 : 5.4);
    mmCtx.strokeStyle = col;
    mmCtx.lineWidth = 2.4;
    mmCtx.beginPath();
    for (var x = 0; x <= w; x += 3) {
      var t = x / w;
      var env = Math.sin(t * Math.PI);
      var y = h / 2 + Math.sin(t * Math.PI * 2 * cyc + phase) * (h * 0.34 * amp) * env;
      if (x === 0) mmCtx.moveTo(x, y); else mmCtx.lineTo(x, y);
    }
    mmCtx.stroke();
  }

  function playChime(freq) {
    curHz = freq; amp = 0.95;
    if (mmHzEl) mmHzEl.textContent = freq + " Hz";
    try {
      var AC = window.AudioContext || window.webkitAudioContext;
      if (AC) {
        if (!ac) ac = new AC();
        if (ac.state === "suspended") ac.resume();
        var now = ac.currentTime;
        var o = ac.createOscillator(), g = ac.createGain();
        o.type = "sine"; o.frequency.value = freq;
        g.gain.setValueAtTime(0.0001, now);
        g.gain.exponentialRampToValueAtTime(0.11, now + 0.05);
        g.gain.exponentialRampToValueAtTime(0.0001, now + 1.3);
        o.connect(g).connect(ac.destination);
        o.start(now); o.stop(now + 1.35);
      }
    } catch (_) {}
    var frames = 0;
    function anim() {
      phase += 0.08; amp = Math.max(0.45, amp * 0.96);
      drawMm();
      if (++frames < 48) requestAnimationFrame(anim);
    }
    anim();
  }

  document.querySelectorAll(".mm-btn").forEach(function (btn) {
    btn.addEventListener("click", function () {
      document.querySelectorAll(".mm-btn").forEach(function (b) { b.classList.toggle("active", b === btn); });
      playChime(parseInt(btn.getAttribute("data-hz") || "432", 10));
    });
  });

  if (mmAmberBtn && mmBox) {
    mmAmberBtn.addEventListener("click", function () {
      var on = mmBox.classList.toggle("amber-night");
      mmAmberBtn.textContent = lang === "en" ? (on ? "Day Canvas" : "Amber Night") : (on ? "恢复浅色" : "切换琥珀暗屏");
      drawMm();
    });
  }

  /* 4-State Light World */
  var worldBox = document.getElementById("worldBox");
  var worldCap = document.getElementById("worldCap");
  var tMoss = document.getElementById("trioMoss"), tOtto = document.getElementById("trioOtto"), tMosto = document.getElementById("trioMosto");
  var lightData = {
    bright: { m: "assets/ip/moss_icon.png?v=20261130i2", o: "assets/ip/otto_icon.png?v=20261130i2", s: "assets/ip/mosto_day.png?v=20261130i2", zh: "亮态：暖光照着桌面，Moss 开心蹦跳探索。", en: "Bright: Warm glow over the desk while Moss hops to explore." },
    tilted: { m: "assets/ip/moss_icon.png?v=20261130i2", o: "assets/ip/otto_icon.png?v=20261130i2", s: "assets/ip/mosto_night.png?v=20261130i2", zh: "偏态：光圈偏开半拍，Mosto 戴着歪金冠站了起来。", en: "Tilted: Beam shifts and Mosto steps up." },
    low: { m: "assets/ip/moss_icon.png?v=20261130i2", o: "assets/ip/otto_icon.png?v=20261130i2", s: "assets/ip/mosto_day.png?v=20261130i2", zh: "低态：Otto 累得打哈欠，Moss 走近一步照样玩。", en: "Low: Otto yawns softly while Moss moves closer." },
    dark: { m: "assets/ip/moss_icon.png?v=20261130i2", o: "assets/ip/otto_icon.png?v=20261130i2", s: "assets/ip/mosto_night.png?v=20261130i2", zh: "月光：大家都歇下了，窗缝月光照着桌角。", en: "Moonlit: Everyone rests under quiet moonlight." }
  };
  var curLight = "bright";

  document.querySelectorAll(".world-bar [data-light]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      curLight = btn.getAttribute("data-light") || "bright";
      document.querySelectorAll(".world-bar [data-light]").forEach(function (b) { b.classList.toggle("active", b === btn); });
      var d = lightData[curLight];
      if (worldBox) worldBox.setAttribute("data-light", curLight);
      if (tMoss) tMoss.src = d.m; if (tOtto) tOtto.src = d.o; if (tMosto) tMosto.src = d.s;
      if (worldCap) worldCap.textContent = lang === "en" ? d.en : d.zh;
    });
  });

  function applyTheme(dark) {
    isDark = dark; setS("mosto-theme", dark ? "dark" : "light");
    document.documentElement.setAttribute("data-theme", dark ? "dark" : "light");
    if (themeBtn) themeBtn.textContent = lang === "en" ? (dark ? "Day" : "Night") : (dark ? "晨雾" : "月夜");
    document.querySelectorAll(".theme-img").forEach(function (img) {
      img.src = dark ? img.getAttribute("data-dark") : img.getAttribute("data-day");
    });
    drawMm();
  }

  function applyLang(next) {
    lang = next === "en" ? "en" : "zh"; setS("mosto-lang", lang);
    document.documentElement.lang = lang === "en" ? "en" : "zh-Hans";
    if (langBtn) langBtn.textContent = lang === "en" ? "中文" : "EN";
    if (themeBtn) themeBtn.textContent = lang === "en" ? (isDark ? "Day" : "Night") : (isDark ? "晨雾" : "月夜");
    document.querySelectorAll("[data-zh][data-en]").forEach(function (el) {
      var t = el.getAttribute(lang === "en" ? "data-en" : "data-zh");
      if (t !== null) el.textContent = t;
    });
    syncMoss();
    if (worldCap && lightData[curLight]) worldCap.textContent = lang === "en" ? lightData[curLight].en : lightData[curLight].zh;
  }

  if (themeBtn) themeBtn.addEventListener("click", function () { applyTheme(!isDark); });
  if (langBtn) langBtn.addEventListener("click", function () { applyLang(lang === "zh" ? "en" : "zh"); });

  var ixReadBar = document.createElement("div");
  ixReadBar.className = "read-progress";
  ixReadBar.setAttribute("aria-hidden", "true");
  document.body.appendChild(ixReadBar);
  window.addEventListener("scroll", function () {
    var y = window.scrollY || 0;
    var h = document.documentElement.scrollHeight - window.innerHeight;
    if (h > 0) ixReadBar.style.width = Math.min(100, (y / h) * 100).toFixed(1) + "%";
  }, { passive: true });

  applyTheme(isDark);
  applyLang(lang);
  drawMm();
})();
