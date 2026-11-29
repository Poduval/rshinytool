// Wizard behaviour: step panels, stepper state, variable search.
(function () {
  "use strict";
  var S = window.StatStudio;

  function setStep(root, n) {
    root.setAttribute("data-step", n);
    root.querySelectorAll(".step-panel").forEach(function (p) {
      p.classList.toggle("is-active", Number(p.getAttribute("data-step")) === n);
    });
    root.querySelectorAll(".step").forEach(function (s) {
      var i = Number(s.getAttribute("data-step"));
      s.classList.toggle("is-active", i === n);
      s.classList.toggle("is-done", i < n);
      var b = s.querySelector("button");
      if (i === n) b.setAttribute("aria-current", "step"); else b.removeAttribute("aria-current");
    });
    var label = root.querySelector(".wiz-next-label");
    if (label) label.textContent = n === 3 ? "Run analysis" : "Next";
    window.scrollTo(0, 0);
    S.refresh();
  }

  function register() {
    Shiny.addCustomMessageHandler("studio:step", function (m) {
      var root = document.getElementById(m.root);
      if (root) setStep(root, Number(m.step));
    });
  }
  document.addEventListener("studio:reset", function () {
    document.querySelectorAll(".wizard").forEach(function (root) {
      setStep(root, 1);
      var q = root.querySelector(".var-search");
      if (q) q.value = "";
    });
  });

  document.addEventListener("input", function (e) {
    var box = e.target.closest(".var-search");
    if (!box) return;
    var q = box.value.trim().toLowerCase();
    box.closest(".data-pane").querySelectorAll(".chip-list .chip").forEach(function (c) {
      var name = (c.getAttribute("data-var") || "").toLowerCase();
      c.classList.toggle("is-hidden", q !== "" && name.indexOf(q) === -1);
    });
  });

  document.addEventListener("DOMContentLoaded", function () {
    if (window.Shiny && Shiny.addCustomMessageHandler) register();
    else document.addEventListener("shiny:connected", register, { once: true });
  });
})();
