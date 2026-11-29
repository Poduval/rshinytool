// Project page: drag-and-drop ordering of the chapter outline, and
// double-click to rename. Sends the new order of chapter ids to the input
// named by the list's data-reorder-input; the server renumbers.
(function () {
  "use strict";

  var S = window.StatStudio || {};
  var dragged = null;

  function clearMarks(list) {
    list.querySelectorAll(".drop-before, .drop-after").forEach(function (el) {
      el.classList.remove("drop-before", "drop-after");
    });
  }

  document.addEventListener("dragstart", function (e) {
    var item = e.target.closest && e.target.closest(".outline-list .outline-item");
    if (!item) return;
    dragged = item;
    item.classList.add("is-dragging");
    e.dataTransfer.effectAllowed = "move";
    e.dataTransfer.setData("text/plain", item.getAttribute("data-chapter-id"));
  });

  document.addEventListener("dragover", function (e) {
    var item = e.target.closest && e.target.closest(".outline-list .outline-item");
    if (!dragged || !item || item === dragged) return;
    e.preventDefault();
    var list = item.parentNode, box = item.getBoundingClientRect();
    clearMarks(list);
    item.classList.add(e.clientY < box.top + box.height / 2 ? "drop-before" : "drop-after");
  });

  document.addEventListener("drop", function (e) {
    var item = e.target.closest && e.target.closest(".outline-list .outline-item");
    if (!dragged || !item || item === dragged) return;
    e.preventDefault();
    var list = item.parentNode, before = item.classList.contains("drop-before");
    clearMarks(list);
    list.insertBefore(dragged, before ? item : item.nextSibling);
    var ids = Array.prototype.map.call(list.querySelectorAll(".outline-item"), function (el) {
      return el.getAttribute("data-chapter-id");
    });
    S.setInput && S.setInput(list.getAttribute("data-reorder-input"), ids);
  });

  document.addEventListener("dragend", function () {
    if (dragged) {
      dragged.classList.remove("is-dragging");
      clearMarks(dragged.parentNode || document);
    }
    dragged = null;
  });

  // Double-click a chapter in the outline: select it and edit its title.
  document.addEventListener("dblclick", function (e) {
    if (!e.target.closest(".outline-list .outline-item")) return;
    setTimeout(function () {
      var input = document.querySelector(".chapter-title input");
      if (input) { input.focus(); input.select(); }
    }, 250);
  });
})();
