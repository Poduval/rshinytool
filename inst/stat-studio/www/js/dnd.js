// Drag-and-drop of variable chips into role slots, with click-to-assign and
// keyboard fallbacks. State lives in the DOM; the server gets the full role
// assignment through one Shiny input per wizard (data-roles-input).
(function () {
  "use strict";
  var S = window.StatStudio;
  var payload = null;   // {name, type} while dragging
  var selected = null;  // chip element chosen by click

  function rootOf(el) { return el.closest(".wizard"); }
  function compatible(slot, type) {
    var a = slot.getAttribute("data-accepts");
    return a === "any" || a === type;
  }

  function emitRoles(root) {
    var out = {};
    root.querySelectorAll(".role-slot").forEach(function (slot) {
      var vars = [];
      slot.querySelectorAll(".slot-chips .chip").forEach(function (c) { vars.push(c.getAttribute("data-var")); });
      out[slot.getAttribute("data-role")] = vars;
      slot.classList.toggle("has-items", vars.length > 0);
    });
    S.setInput(root.getAttribute("data-roles-input"), out);
  }

  function makeChip(name, type) {
    var chip = document.createElement("div");
    chip.className = "chip in-slot " + type;
    chip.setAttribute("data-var", name);
    chip.setAttribute("data-type", type);
    var glyph = document.createElement("span");
    glyph.className = "chip-glyph";
    glyph.textContent = type === "numeric" ? "#" : "Aa";
    var label = document.createElement("span");
    label.className = "chip-name";
    label.textContent = name;
    var tag = document.createElement("span");
    tag.className = "chip-type";
    tag.textContent = type;
    var rm = document.createElement("button");
    rm.type = "button";
    rm.className = "chip-remove";
    rm.setAttribute("aria-label", "Remove " + name);
    rm.innerHTML = "&times;";
    chip.appendChild(glyph); chip.appendChild(label); chip.appendChild(tag); chip.appendChild(rm);
    return chip;
  }

  function hasVar(box, name) {
    return Array.prototype.some.call(box.children, function (c) { return c.getAttribute("data-var") === name; });
  }

  function assign(slot, name, type) {
    if (!compatible(slot, type)) {
      S.toast("\"" + name + "\" is " + type + "; this slot takes " + slot.getAttribute("data-accepts") + " variables.", "warn");
      return false;
    }
    var box = slot.querySelector(".slot-chips");
    if (hasVar(box, name)) return true;
    if (slot.getAttribute("data-multiple") !== "true") box.innerHTML = "";
    box.appendChild(makeChip(name, type));
    emitRoles(rootOf(slot));
    return true;
  }

  function markSlots(root, type) {
    root.querySelectorAll(".role-slot").forEach(function (s) {
      var ok = type !== null && compatible(s, type);
      s.classList.toggle("is-compatible", type !== null && ok);
      s.classList.toggle("is-incompatible", type !== null && !ok);
    });
  }
  function clearMarks() {
    document.querySelectorAll(".role-slot").forEach(function (s) {
      s.classList.remove("is-compatible", "is-incompatible", "is-over");
    });
  }
  function deselect() {
    if (selected) selected.classList.remove("is-selected");
    selected = null;
    document.body.classList.remove("has-selection");
    clearMarks();
  }

  // --- native drag and drop ---
  document.addEventListener("dragstart", function (e) {
    var chip = e.target.closest && e.target.closest(".data-pane .chip");
    if (!chip) return;
    deselect();
    payload = { name: chip.getAttribute("data-var"), type: chip.getAttribute("data-type") };
    e.dataTransfer.setData("text/plain", payload.name);
    e.dataTransfer.effectAllowed = "copy";
    chip.classList.add("is-dragging");
    document.body.classList.add("is-dragging");
    markSlots(rootOf(chip), payload.type);
  });
  document.addEventListener("dragend", function () {
    payload = null;
    document.body.classList.remove("is-dragging");
    document.querySelectorAll(".chip.is-dragging").forEach(function (c) { c.classList.remove("is-dragging"); });
    clearMarks();
  });
  document.addEventListener("dragover", function (e) {
    var slot = payload && e.target.closest && e.target.closest(".role-slot");
    if (!slot) return;
    if (compatible(slot, payload.type)) {
      e.preventDefault();
      e.dataTransfer.dropEffect = "copy";
      slot.classList.add("is-over");
    }
  });
  document.addEventListener("dragleave", function (e) {
    var slot = e.target.closest && e.target.closest(".role-slot");
    if (slot && !slot.contains(e.relatedTarget)) slot.classList.remove("is-over");
  });
  document.addEventListener("drop", function (e) {
    var slot = payload && e.target.closest && e.target.closest(".role-slot");
    if (!slot) return;
    e.preventDefault();
    assign(slot, payload.name, payload.type);
    slot.classList.remove("is-over");
  });

  // --- click to select, click a slot to assign (also works on touch) ---
  document.addEventListener("click", function (e) {
    var rm = e.target.closest(".chip-remove");
    if (rm) {
      var chip = rm.closest(".chip"), root = rootOf(rm);
      chip.remove();
      emitRoles(root);
      return;
    }
    var pane = e.target.closest(".data-pane .chip");
    if (pane) {
      if (selected === pane) { deselect(); return; }
      deselect();
      selected = pane;
      pane.classList.add("is-selected");
      document.body.classList.add("has-selection");
      markSlots(rootOf(pane), pane.getAttribute("data-type"));
      return;
    }
    var slot = e.target.closest(".role-slot");
    if (slot && selected && rootOf(slot) === rootOf(selected)) {
      if (assign(slot, selected.getAttribute("data-var"), selected.getAttribute("data-type"))) deselect();
    }
  });

  // double-click a variable: send it to the first fitting slot
  document.addEventListener("dblclick", function (e) {
    var chip = e.target.closest(".data-pane .chip");
    if (!chip) return;
    var root = rootOf(chip), type = chip.getAttribute("data-type"), name = chip.getAttribute("data-var");
    var slots = Array.prototype.filter.call(root.querySelectorAll(".role-slot"), function (s) { return compatible(s, type); });
    var empty = slots.filter(function (s) { return !s.classList.contains("has-items"); })[0];
    var target = empty || slots.filter(function (s) { return s.getAttribute("data-multiple") === "true"; })[0] || slots[0];
    deselect();
    if (target) assign(target, name, type);
    else S.toast("No slot accepts a " + type + " variable here.", "warn");
  });

  // keyboard: Enter/Space acts like a click on chips and slots; Escape cancels
  document.addEventListener("keydown", function (e) {
    if (e.key === "Escape") { deselect(); return; }
    if (e.key !== "Enter" && e.key !== " ") return;
    var t = e.target;
    if (t.matches && (t.matches(".data-pane .chip") || t.matches(".role-slot"))) {
      e.preventDefault();
      t.click();
    }
  });

  function resetAll() {
    deselect();
    document.querySelectorAll(".wizard").forEach(function (root) {
      root.querySelectorAll(".slot-chips").forEach(function (b) { b.innerHTML = ""; });
      emitRoles(root);
    });
  }

  document.addEventListener("studio:reset", resetAll);

  // Fill the slots from a saved assignment ({role: [variables]}). The variable
  // list renders when the wizard first becomes visible, so retry briefly.
  function applyRoles(rootId, roles, tries) {
    var root = document.getElementById(rootId);
    if (!root) return;
    var chips = root.querySelectorAll(".data-pane .chip");
    if (!chips.length && tries > 0) {
      setTimeout(function () { applyRoles(rootId, roles, tries - 1); }, 60);
      return;
    }
    var types = {};
    Array.prototype.forEach.call(chips, function (c) {
      types[c.getAttribute("data-var")] = c.getAttribute("data-type");
    });
    deselect();
    root.querySelectorAll(".role-slot").forEach(function (slot) {
      var box = slot.querySelector(".slot-chips");
      box.innerHTML = "";
      [].concat(roles[slot.getAttribute("data-role")] || []).forEach(function (name) {
        if (types[name] && compatible(slot, types[name])) box.appendChild(makeChip(name, types[name]));
      });
    });
    emitRoles(root);
  }

  function register() {
    document.querySelectorAll(".wizard").forEach(emitRoles);
    Shiny.addCustomMessageHandler("studio:set-roles", function (m) {
      applyRoles(m.root, m.roles || {}, 50);
    });
  }
  document.addEventListener("DOMContentLoaded", function () {
    if (window.Shiny && Shiny.addCustomMessageHandler) register();
    else document.addEventListener("shiny:connected", register, { once: true });
  });
  document.addEventListener("shiny:connected", function () {
    document.querySelectorAll(".wizard").forEach(emitRoles);
  });
})();
