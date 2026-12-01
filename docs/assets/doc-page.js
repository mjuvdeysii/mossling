(function () {
  "use strict";

  function getS(k) { try { return localStorage.getItem(k); } catch (_) { return null; } }
  function setS(k, v) { try { localStorage.setItem(k, v); } catch (_) {} }

  var prefersDark = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches;
  var isDark = getS("mosto-theme") ? getS("mosto-theme") === "dark" : prefersDark;
  var lang = getS("mosto-lang") === "en" ? "en" : "zh";

  var siteNav = document.getElementById("siteNav");
  var langBtn = document.getElementById("langBtn");
  var themeBtn = document.getElementById("themeBtn");
  var themeBtnLabel = document.getElementById("themeBtnLabel");

  function applyTheme(dark) {
    isDark = dark;
    setS("mosto-theme", dark ? "dark" : "light");
    document.documentElement.setAttribute("data-theme", dark ? "dark" : "light");
    if (themeBtn) themeBtn.setAttribute("aria-pressed", String(dark));
    if (themeBtnLabel) themeBtnLabel.textContent = lang === "en" ? (dark ? "Day" : "Night") : (dark ? "晨雾" : "月夜");
    document.querySelectorAll(".theme-img").forEach(function (img) {
      var next = dark ? img.getAttribute("data-dark") : img.getAttribute("data-day");
      if (next) img.src = next;
    });
  }

  function applyLang(next) {
    lang = next === "en" ? "en" : "zh";
    setS("mosto-lang", lang);
    document.documentElement.setAttribute("data-lang", lang);
    document.documentElement.lang = lang === "en" ? "en" : "zh-Hans";
    var titleEl = document.querySelector("title");
    if (titleEl) {
      var dt = titleEl.getAttribute(lang === "en" ? "data-en" : "data-zh");
      if (dt) document.title = dt;
    }
    if (langBtn) {
      langBtn.textContent = lang === "en" ? "中文" : "EN";
      langBtn.setAttribute("aria-label", lang === "en" ? "Switch to Chinese" : "切换为英文");
    }
    if (themeBtn) {
      themeBtn.setAttribute("aria-label", lang === "en" ? "Toggle light or dark appearance" : "切换昼夜外观");
    }
    if (themeBtnLabel) themeBtnLabel.textContent = lang === "en" ? (isDark ? "Day" : "Night") : (isDark ? "晨雾" : "月夜");
    document.querySelectorAll("[data-zh][data-en]").forEach(function (el) {
      if (el.tagName === "TITLE") return;
      var t = el.getAttribute(lang === "en" ? "data-en" : "data-zh");
      if (t !== null) el.textContent = t;
    });
  }

  function onScroll() {
    if (siteNav) siteNav.classList.toggle("is-scrolled", (window.scrollY || 0) > 12);
  }
  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();

  if (themeBtn) themeBtn.addEventListener("click", function () { applyTheme(!isDark); });
  if (langBtn) langBtn.addEventListener("click", function () { applyLang(lang === "zh" ? "en" : "zh"); });

  applyTheme(isDark);
  applyLang(lang);
})();
