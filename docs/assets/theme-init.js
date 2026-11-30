(function () {
  var savedTheme = null;
  var savedLang = null;
  try {
    savedTheme = localStorage.getItem("mosto-theme");
    savedLang = localStorage.getItem("mosto-lang");
  } catch (_) {}
  var prefersDark = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches;
  var isDark = savedTheme ? savedTheme === "dark" : prefersDark;
  document.documentElement.setAttribute("data-theme", isDark ? "dark" : "light");
  if (savedLang === "en") {
    document.documentElement.lang = "en";
  }
})();
