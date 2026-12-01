(function () {
  "use strict";

  function getS(k) { try { return localStorage.getItem(k); } catch (_) { return null; } }
  function setS(k, v) { try { localStorage.setItem(k, v); } catch (_) {} }

  var prefersDark = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches;
  var reducedMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  var saved = getS("mosto-theme");
  var isDark = saved ? saved === "dark" : prefersDark;

  var siteNav = document.getElementById("siteNav");
  var themeBtn = document.getElementById("kb-theme-btn");
  var themeLabel = document.getElementById("kb-theme-label");

  function applyTheme(d) {
    isDark = d;
    setS("mosto-theme", d ? "dark" : "light");
    document.documentElement.setAttribute("data-theme", d ? "dark" : "light");
    if (themeLabel) themeLabel.textContent = d ? "晨雾" : "月夜";
    document.querySelectorAll(".theme-img").forEach(function (img) {
      var next = d ? img.getAttribute("data-dark") : img.getAttribute("data-day");
      if (next) img.src = next;
    });
  }
  applyTheme(isDark);
  if (themeBtn) themeBtn.addEventListener("click", function () { applyTheme(!isDark); });

  var soundOn = false;
  var ac = null;
  var soundBtn = document.getElementById("kb-sound-btn");
  function playTick(freq) {
    if (!soundOn) return;
    try {
      var AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      if (!ac) ac = new AC();
      if (ac.state === "suspended") ac.resume();
      var now = ac.currentTime, o = ac.createOscillator(), g = ac.createGain();
      o.type = "triangle";
      o.frequency.setValueAtTime(freq || 350, now);
      o.frequency.exponentialRampToValueAtTime(115, now + 0.032);
      g.gain.setValueAtTime(0.06, now);
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.036);
      o.connect(g).connect(ac.destination);
      o.start(now); o.stop(now + 0.04);
    } catch (_) {}
  }
  if (soundBtn) {
    soundBtn.addEventListener("click", function () {
      soundOn = !soundOn;
      soundBtn.setAttribute("aria-pressed", String(soundOn));
      soundBtn.textContent = soundOn ? "按键轻响：开" : "按键轻响：关";
      if (soundOn) playTick(420);
    });
  }

  var pills = document.querySelectorAll(".kb-demo-pill");
  var c1 = document.getElementById("kb-c1");
  var c2 = document.getElementById("kb-c2");
  var c3 = document.getElementById("kb-c3");
  var fix = document.getElementById("kb-fix");
  var inpView = document.getElementById("kb-input-view");
  var clearBtn = document.getElementById("kb-clear-btn");
  var avatar = document.getElementById("kb-mosto-avatar");
  var qwGrid = document.getElementById("kb-visual-grid");
  var t9Grid = document.getElementById("kb-t9-grid");
  var endowTxt = document.getElementById("kb-endow-txt");
  var mode = "qwerty";
  var buf = "nihap";
  var committed = "";
  var rescueCount = 1;

  function bumpRescue(label) {
    rescueCount += 1;
    if (endowTxt) {
      endowTxt.textContent = label || ("本轮已自动救回 " + rescueCount + " 次偏触 · 免开完全访问直接装机");
    }
  }

  var dict = {
    "nihap": ["你好", "你好吗", "你好呀", "按偏 p 自动纠为 o"],
    "nihao": ["你好", "你好吗", "你好呀", "全拼直出"],
    "woxiangg": ["我想", "我想说", "我想去", "多按尾键 g 自动去抖"],
    "woxiang": ["我想", "我想说", "我想去", "全拼高频联想"],
    "bzd": ["不知道", "不知情", "标志着", "三键简拼直出高频词"],
    "mingtian": ["明天见", "明天", "明天去", "断网毫秒级整句联想"],
    "xiexie": ["谢谢", "谢谢你", "谢谢啦", "全拼直出"],
    "wanan": ["晚安", "晚安啦", "晚安好梦", "全拼直出"],
    "haode": ["好的", "好的呢", "好地方", "全拼直出"]
  };
  var t9Map = {
    "6442": ["你好", "你好吗", "你好呀", "九宫格匹配：6-4-4-2"],
    "9694": ["我想", "我想说", "我想去", "九宫格匹配：9-6-9-4"],
    "293": ["不知道", "不知情", "标志着", "九宫格简拼：2-9-3"],
    "6464": ["明天", "明天见", "明朝", "九宫格联想"],
    "9262": ["晚安", "晚安啦", "晚点", "九宫格匹配"]
  };

  function hopAvatar() {
    if (!avatar || reducedMotion) return;
    avatar.classList.remove("hop");
    void avatar.offsetWidth;
    avatar.classList.add("hop");
    setTimeout(function () { avatar.classList.remove("hop"); }, 160);
  }
  function clearHighlights() {
    document.querySelectorAll("#kb-visual-grid .kcap").forEach(function (k) { k.classList.remove("accent", "amber"); });
  }
  function syncKb() {
    if (inpView) inpView.textContent = (committed ? committed + " " : "") + (buf || (mode === "t9" ? "点 2-9 键" : "点字母试打"));
    var map = mode === "t9" ? t9Map : dict;
    var h = map[buf];
    if (!h && buf) {
      Object.keys(map).some(function (k) { if (k.indexOf(buf) === 0) { h = map[k]; return true; } return false; });
    }
    if (h) {
      if (c1) c1.textContent = h[0];
      if (c2) c2.textContent = h[1];
      if (c3) c3.textContent = h[2];
      if (fix) fix.textContent = h[3];
    } else if (buf) {
      if (c1) c1.textContent = buf;
      if (c2) c2.textContent = "你好";
      if (c3) c3.textContent = "好的";
      if (fix) fix.textContent = mode === "t9" ? "试试 6442 / 293" : "试试 nihap / bzd";
    } else {
      if (c1) c1.textContent = "你好";
      if (c2) c2.textContent = "谢谢";
      if (c3) c3.textContent = "晚安";
      if (fix) fix.textContent = "已上屏";
    }
  }
  function handleQwertyKey(ch) {
    clearHighlights();
    var btn = document.querySelector('#kb-visual-grid .kcap[data-k="' + ch + '"]');
    if (btn) {
      btn.classList.add("accent");
      setTimeout(function () { btn.classList.remove("accent"); }, 160);
    }
    playTick(ch === "back" ? 230 : 340 + Math.random() * 40);
    hopAvatar();
    if (ch === "back") {
      if (buf.length) buf = buf.slice(0, -1);
      else if (committed.length) committed = committed.slice(0, -1);
    } else {
      if (buf === "nihap" && !committed) buf = "";
      buf = (buf + ch).slice(0, 12);
    }
    syncKb();
  }

  pills.forEach(function (p) {
    p.addEventListener("click", function () {
      pills.forEach(function (x) { x.classList.toggle("active", x === p); });
      if (mode === "t9") {
        mode = "qwerty";
        document.querySelectorAll("[data-kbmode]").forEach(function (b) { b.classList.toggle("active", b.getAttribute("data-kbmode") === "qwerty"); });
        if (qwGrid) qwGrid.hidden = false;
        if (t9Grid) t9Grid.hidden = true;
      }
      committed = "";
      buf = p.getAttribute("data-p") || "nihap";
      if (inpView) inpView.textContent = buf;
      if (c1) c1.textContent = p.getAttribute("data-c1");
      if (c2) c2.textContent = p.getAttribute("data-c2");
      if (c3) c3.textContent = p.getAttribute("data-c3");
      if (fix) fix.textContent = p.getAttribute("data-fix");
      var hit = p.getAttribute("data-hit") || "";
      var target = p.getAttribute("data-target") || "";
      document.querySelectorAll("#kb-visual-grid .kcap").forEach(function (k) {
        var ch = k.getAttribute("data-k");
        k.classList.toggle("accent", hit !== "" && ch === hit);
        k.classList.toggle("amber", target !== "" && ch === target);
      });
      bumpRescue();
      playTick(400);
      hopAvatar();
    });
  });

  [c1, c2, c3].forEach(function (btn) {
    if (!btn) return;
    btn.addEventListener("click", function () {
      if (!btn.textContent) return;
      committed = (committed + btn.textContent).slice(-14);
      buf = "";
      clearHighlights();
      bumpRescue("已精准上屏「" + committed + "」 · 立即装到 iPhone 日常使用");
      playTick(510);
      hopAvatar();
      syncKb();
    });
  });

  if (clearBtn) {
    clearBtn.addEventListener("click", function () {
      committed = ""; buf = ""; clearHighlights(); playTick(220); syncKb();
    });
  }
  document.querySelectorAll("#kb-visual-grid .kcap").forEach(function (k) {
    k.addEventListener("click", function () { handleQwertyKey(k.getAttribute("data-k") || ""); });
  });
  document.querySelectorAll("[data-kbmode]").forEach(function (b) {
    b.addEventListener("click", function () {
      var isT9 = b.getAttribute("data-kbmode") === "t9";
      mode = isT9 ? "t9" : "qwerty";
      document.querySelectorAll("[data-kbmode]").forEach(function (x) { x.classList.toggle("active", x === b); });
      if (qwGrid) qwGrid.hidden = isT9;
      if (t9Grid) t9Grid.hidden = !isT9;
      buf = isT9 ? "6442" : "nihap";
      committed = "";
      clearHighlights();
      syncKb();
      playTick(390);
    });
  });
  document.querySelectorAll("[data-t9]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var v = btn.getAttribute("data-t9") || "";
      btn.classList.add("accent");
      setTimeout(function () { btn.classList.remove("accent"); }, 150);
      playTick(v === "back" ? 230 : 350);
      hopAvatar();
      if (v === "clear") { buf = ""; committed = ""; }
      else if (v === "back") { if (buf.length) buf = buf.slice(0, -1); else committed = committed.slice(0, -1); }
      else if (v === "0") { if (c1 && c1.textContent) { committed = (committed + c1.textContent).slice(-14); buf = ""; bumpRescue(); } }
      else { if (buf === "6442" && !committed) buf = ""; buf = (buf + v).slice(0, 8); }
      syncKb();
    });
  });
  document.addEventListener("keydown", function (e) {
    if (e.metaKey || e.ctrlKey || e.altKey) return;
    var tag = (e.target && e.target.tagName) ? e.target.tagName.toLowerCase() : "";
    if (tag === "input" || tag === "textarea" || window.scrollY > 680 || mode !== "qwerty") return;
    if (/^[a-z]$/i.test(e.key)) handleQwertyKey(e.key.toLowerCase());
    else if (e.key === "Backspace") { e.preventDefault(); handleQwertyKey("back"); }
    else if (e.key === " " && buf && c1) { e.preventDefault(); c1.click(); }
  });

  /* Visual Lab 1: Click-Anywhere 2D Gaussian Touch Geometry */
  var hmScenarios = {
    nihap: { k1: "i", k2: "o", k3: "p", dx: 212, dy: 40, tx: 150, conf: "96%", path: "M 205 40 Q 180 10 156 36", label: "nihap · 偏右落点 → 拉回「o」" },
    woxiangg: { k1: "f", k2: "g", k3: "h", dx: 168, dy: 40, tx: 150, conf: "98%", path: "M 168 40 Q 159 16 150 36", label: "woxiangg · 尾键去抖 → 「我想」" },
    bzd: { k1: "b", k2: "z", k3: "d", dx: 57, dy: 40, tx: 243, conf: "99%", path: "M 64 40 Q 150 6 236 36", label: "bzd · 联合解码 → 「不知道」" }
  };
  var hmK1 = document.getElementById("hmK1"), hmK2 = document.getElementById("hmK2"), hmK3 = document.getElementById("hmK3");
  var hmOuter = document.getElementById("hmOuter"), hmHalo = document.getElementById("hmHalo"), hmDot = document.getElementById("hmDot");
  var hmTgt = document.getElementById("hmTarget"), hmArrow = document.getElementById("hmArrow"), hmLbl = document.getElementById("hmLabel"), hmConf = document.getElementById("hmConf");
  var hmSvg = document.getElementById("kbHeatSvg");

  function setHeatmap(d) {
    if (!hmK1 || !hmOuter) return;
    hmK1.textContent = d.k1; hmK2.textContent = d.k2; hmK3.textContent = d.k3;
    hmOuter.setAttribute("cx", d.dx); hmOuter.setAttribute("cy", d.dy);
    hmHalo.setAttribute("cx", d.dx); hmHalo.setAttribute("cy", d.dy);
    hmDot.setAttribute("cx", d.dx); hmDot.setAttribute("cy", d.dy);
    hmTgt.setAttribute("cx", d.tx); hmArrow.setAttribute("d", d.path);
    hmLbl.textContent = d.label;
    if (hmConf) hmConf.textContent = d.conf;
  }
  document.querySelectorAll("[data-hm]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var d = hmScenarios[btn.getAttribute("data-hm") || "nihap"];
      if (!d) return;
      document.querySelectorAll("[data-hm]").forEach(function (b) { b.classList.toggle("active", b === btn); });
      setHeatmap(d);
    });
  });
  if (hmSvg) {
    hmSvg.addEventListener("click", function (ev) {
      var rect = hmSvg.getBoundingClientRect();
      var x = Math.round(((ev.clientX - rect.left) / rect.width) * 300);
      var y = Math.round(((ev.clientY - rect.top) / rect.height) * 134);
      if (y < 14 || y > 68 || x < 16 || x > 284) return;
      var tx = 150;
      var conf = Math.max(82, Math.min(99, Math.round(99 - Math.abs(x - tx) * 0.14))) + "%";
      var dPath = "M " + x + " " + y + " Q " + Math.round((x + tx) / 2) + " " + Math.max(6, y - 28) + " " + tx + " 38";
      setHeatmap({ k1: hmK1.textContent, k2: hmK2.textContent, k3: hmK3.textContent, dx: x, dy: y, tx: tx, conf: conf, path: dPath, label: "落点 (" + x + "," + y + ") → " + conf + " 拉回「" + hmK2.textContent + "」" });
    });
  }

  /* Visual Lab 2: Live Inline Math Chat */
  var mathInp = document.getElementById("mathInput");
  var mathRes = document.getElementById("mathResultBtn");
  var mathChat = document.getElementById("mathChatOut");
  var curAns = "384";

  function safeEvalMath(str) {
    var m = str.match(/(-?\d+(?:\.\d+)?)\s*([+\-*/×÷])\s*(-?\d+(?:\.\d+)?)\s*=?$/);
    if (!m) return null;
    var a = parseFloat(m[1]), op = m[2], b = parseFloat(m[3]), r = null;
    if (op === "+") r = a + b;
    else if (op === "-") r = a - b;
    else if (op === "*" || op === "×") r = a * b;
    else if (op === "/" || op === "÷") r = b !== 0 ? a / b : null;
    if (r === null || !isFinite(r)) return null;
    return Number.isInteger(r) ? String(r) : String(Math.round(r * 100) / 100);
  }
  function refreshMath() {
    if (!mathInp || !mathRes) return;
    var out = safeEvalMath(mathInp.value.trim());
    if (out !== null) { curAns = out; mathRes.textContent = "= " + out; }
    else { curAns = ""; mathRes.textContent = "输入="; }
  }
  if (mathInp) mathInp.addEventListener("input", refreshMath);
  document.querySelectorAll("[data-expr]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      document.querySelectorAll("[data-expr]").forEach(function (b) { b.classList.toggle("active", b === btn); });
      if (mathInp) mathInp.value = btn.getAttribute("data-expr") || "";
      refreshMath();
    });
  });
  if (mathRes) {
    mathRes.addEventListener("click", function () {
      if (!curAns || !mathInp) return;
      var v = mathInp.value.trim();
      if (v.slice(-1) !== "=") v += "=";
      mathInp.value = v + curAns;
      if (mathChat) mathChat.textContent = mathInp.value;
    });
  }

  /* Visual Lab 3: Interactive Sandbox vs Cloud Privacy Switch */
  var privOff = document.getElementById("privCloudOff");
  var privOn = document.getElementById("privCloudOn");
  var privBadge = document.getElementById("privBadge");
  document.querySelectorAll("[data-priv]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var isCloud = btn.getAttribute("data-priv") === "cloud";
      document.querySelectorAll("[data-priv]").forEach(function (b) { b.classList.toggle("active", b === btn); });
      if (privOff) privOff.hidden = isCloud;
      if (privOn) privOn.hidden = !isCloud;
      if (privBadge) {
        privBadge.textContent = isCloud ? "需完全访问" : "免完全访问";
        privBadge.style.color = isCloud ? "var(--mw-coral)" : "var(--mw-moss)";
      }
    });
  });

  var rBar = document.getElementById("kbReadBar");
  var sCta = document.getElementById("kbStickyCta");
  var supSec = document.getElementById("support");
  function onScroll() {
    var y = window.scrollY || 0;
    if (siteNav) siteNav.classList.toggle("is-scrolled", y > 18);
    var h = document.documentElement.scrollHeight - window.innerHeight;
    if (rBar && h > 0) rBar.style.width = Math.min(100, (y / h) * 100).toFixed(1) + "%";
    if (sCta) {
      var nearSup = supSec ? supSec.getBoundingClientRect().top < window.innerHeight - 100 : false;
      sCta.classList.toggle("show", y > 500 && !nearSup);
    }
  }
  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();
})();
