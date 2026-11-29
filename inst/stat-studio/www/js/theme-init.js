// Runs in <head>: apply the saved/system colour theme before first paint.
(function () {
  document.documentElement.lang = "en";
  try {
    var saved = localStorage.getItem("studio-theme");
    var dark = saved ? saved === "dark" : window.matchMedia("(prefers-color-scheme: dark)").matches;
    document.documentElement.setAttribute("data-theme", dark ? "dark" : "light");
  } catch (e) { document.documentElement.setAttribute("data-theme", "light"); }
})();
