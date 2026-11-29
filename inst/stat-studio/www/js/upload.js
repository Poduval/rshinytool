// File drop zones (new project page, open a project file), wired to Shiny's fileInput.
(function () {
  "use strict";

  function fileInputOf(zone) { return zone.querySelector("input[type=file]"); }
  function hasFiles(e) {
    return e.dataTransfer && Array.prototype.indexOf.call(e.dataTransfer.types || [], "Files") !== -1;
  }

  // Never let the browser navigate to a dropped file.
  ["dragover", "drop"].forEach(function (type) {
    window.addEventListener(type, function (e) { if (hasFiles(e)) e.preventDefault(); });
  });

  document.addEventListener("click", function (e) {
    var zone = e.target.closest(".dropzone");
    if (!zone || e.target.closest("input")) return;
    var input = fileInputOf(zone);
    if (input) { input.value = ""; input.click(); }   // cleared, so the same file can be chosen again
  });
  document.addEventListener("keydown", function (e) {
    var zone = e.target.closest && e.target.closest(".dropzone");
    if (zone && (e.key === "Enter" || e.key === " ") && e.target === zone) {
      e.preventDefault();
      var input = fileInputOf(zone);
      if (input) { input.value = ""; input.click(); }
    }
  });
  document.addEventListener("dragover", function (e) {
    var zone = e.target.closest && e.target.closest(".dropzone");
    if (zone && hasFiles(e)) { e.preventDefault(); zone.classList.add("is-over"); }
  });
  document.addEventListener("dragleave", function (e) {
    var zone = e.target.closest && e.target.closest(".dropzone");
    if (zone && !zone.contains(e.relatedTarget)) zone.classList.remove("is-over");
  });
  document.addEventListener("drop", function (e) {
    var zone = e.target.closest && e.target.closest(".dropzone");
    if (!zone || !hasFiles(e)) return;
    e.preventDefault();
    zone.classList.remove("is-over");
    var input = fileInputOf(zone);
    if (!input || !e.dataTransfer.files.length) return;
    input.files = e.dataTransfer.files;
    input.dispatchEvent(new Event("change", { bubbles: true }));
  });
})();
