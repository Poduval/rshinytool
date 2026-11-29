// Core glue: navigation, toasts, theme toggle, tabs. Talks to Shiny only
// through Shiny.setInputValue and custom message handlers.
(function () {
  "use strict";

  var S = (window.StatStudio = window.StatStudio || {});

  S.setInput = function (name, value) {
    if (window.Shiny && Shiny.setInputValue) Shiny.setInputValue(name, value, { priority: "event" });
  };

  // Ask Shiny to re-measure outputs after something became visible.
  S.refresh = function () {
    setTimeout(function () { window.dispatchEvent(new Event("resize")); }, 30);
  };

  S.toast = function (message, type) {
    var host = document.querySelector(".toasts");
    if (!host) return;
    var el = document.createElement("div");
    el.className = "toast " + (type || "info");
    el.setAttribute("role", type === "error" ? "alert" : "status");
    el.textContent = message;
    host.appendChild(el);
    var ttl = type === "error" || type === "warn" ? 6500 : 3800;
    setTimeout(function () {
      el.classList.add("is-leaving");
      setTimeout(function () { el.remove(); }, 300);
    }, ttl);
  };

  // Elements carrying data-set-input send their data-value to that input.
  document.addEventListener("click", function (e) {
    var el = e.target.closest("[data-set-input]");
    if (!el || el.disabled) return;
    var ask = el.getAttribute("data-confirm");
    if (ask && !window.confirm(ask)) return;
    S.setInput(el.getAttribute("data-set-input"), el.getAttribute("data-value"));
  });

  // Analysis info popup: native <dialog>, opened by [data-info-open="<id>"].
  document.addEventListener("click", function (e) {
    var open = e.target.closest("[data-info-open]");
    if (open) {
      var dlg = document.getElementById(open.getAttribute("data-info-open"));
      if (dlg && dlg.showModal) dlg.showModal();
      return;
    }
    if (e.target.closest("[data-info-close]")) {
      var d = e.target.closest("dialog");
      if (d) d.close();
    } else if (e.target.tagName === "DIALOG" && e.target.classList.contains("info-dialog")) {
      e.target.close(); // click on the backdrop
    }
  });

  // Dropdown menus built on <details>: close on outside click or after a choice.
  document.addEventListener("click", function (e) {
    document.querySelectorAll("details.move-menu[open]").forEach(function (d) {
      if (!d.contains(e.target) || e.target.closest(".menu button, .menu a")) d.removeAttribute("open");
    });
  });

  // Theme toggle
  function syncThemeIcon() {
    var dark = document.documentElement.getAttribute("data-theme") === "dark";
    var btn = document.querySelector(".theme-toggle");
    if (btn) btn.setAttribute("aria-pressed", dark ? "true" : "false");
  }
  document.addEventListener("click", function (e) {
    if (!e.target.closest(".theme-toggle")) return;
    var next = document.documentElement.getAttribute("data-theme") === "dark" ? "light" : "dark";
    document.documentElement.setAttribute("data-theme", next);
    try { localStorage.setItem("studio-theme", next); } catch (err) {}
    syncThemeIcon();
  });

  // Result tabs (pure CSS/JS, no Bootstrap)
  document.addEventListener("click", function (e) {
    var btn = e.target.closest(".tab-btn");
    if (!btn) return;
    var set = btn.closest(".tabset");
    var id = btn.getAttribute("data-tab");
    set.querySelectorAll(".tab-btn").forEach(function (b) { b.classList.toggle("is-active", b === btn); });
    set.querySelectorAll(".tab-panel").forEach(function (p) {
      p.classList.toggle("is-active", p.getAttribute("data-tab") === id);
    });
    S.refresh();
  });

  function showView(view) {
    document.querySelectorAll(".view").forEach(function (v) {
      v.classList.toggle("is-active", v.getAttribute("data-view") === view);
    });
    document.querySelectorAll(".crumb").forEach(function (c) {
      var target = c.getAttribute("data-view-btn");
      var on = target === view || (target === "project" && (view === "hub" || view.indexOf("wiz-") === 0));
      c.classList.toggle("is-active", on);
      if (on) c.setAttribute("aria-current", "page"); else c.removeAttribute("aria-current");
    });
    window.scrollTo(0, 0);
    S.refresh();
  }

  function register() {
    Shiny.addCustomMessageHandler("studio:view", function (m) { showView(m.view); });
    Shiny.addCustomMessageHandler("studio:reset", function (_m) {
      document.dispatchEvent(new CustomEvent("studio:reset"));
    });
    Shiny.addCustomMessageHandler("studio:toast", function (m) { S.toast(m.message, m.type); });
  }

  document.addEventListener("DOMContentLoaded", function () {
    syncThemeIcon();
    showView("landing");
    if (window.Shiny && Shiny.addCustomMessageHandler) register();
    else document.addEventListener("shiny:connected", register, { once: true });
  });
})();
