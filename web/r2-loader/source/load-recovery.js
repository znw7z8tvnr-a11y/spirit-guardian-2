/* Manual recovery after Godot's own download attempts have failed. */
(function () {
 "use strict";
 let reloading = false;
 const views = new WeakMap();
 function focusWithoutScrolling(button) {
  try { button.focus({preventScroll: true}); }
  catch (_) { try { button.focus(); } catch (_) {} }
 }
 globalThis.SGLoadRecovery = {
  show(container) {
   if (!container) return null;
   const existing = views.get(container);
   if (existing && existing.button.parentNode === container && existing.message.parentNode === container && existing.note.parentNode === container) {
    existing.button.disabled = reloading;
    existing.button.textContent = reloading ? "正在重新載入…" : "重新載入";
    return existing.button;
   }
   const active = document.activeElement;
   const shouldFocus = !active || active === document.body || active.id === "canvas" || container.contains(active);
   container.textContent = "";
   container.setAttribute("role", "alert");
   const message = document.createElement("div");
   message.textContent = "遊戲載入失敗。請確認網路連線後重試；若仍失敗，請重新開啟頁面或更新瀏覽器。";
   const note = document.createElement("div");
   note.textContent = "重新載入不會主動清除本機進度。";
   note.style.marginTop = "12px";
   const button = document.createElement("button");
   button.type = "button";
   button.textContent = reloading ? "正在重新載入…" : "重新載入";
   button.disabled = reloading;
   Object.assign(button.style, {minHeight: "48px", maxWidth: "100%", padding: "12px 20px", marginTop: "16px", fontSize: "18px", color: "#ffffff", background: "#29365a", border: "1px solid #a7b9ed", borderRadius: "8px", cursor: "pointer"});
   button.addEventListener("click", function () {
    if (reloading) return;
    const hadFocus = document.activeElement === button;
    reloading = true;
    button.disabled = true;
    button.textContent = "正在重新載入…";
    try { globalThis.location.reload(); }
    catch (_) {
     reloading = false;
     button.disabled = false;
     button.textContent = "重新載入";
     message.textContent = "目前無法重新載入，請使用瀏覽器的重新整理功能。";
     if (hadFocus && (!document.activeElement || document.activeElement === document.body || document.activeElement === button)) focusWithoutScrolling(button);
    }
   });
   container.appendChild(message); container.appendChild(note); container.appendChild(button);
   views.set(container, {message, note, button});
   if (!reloading && shouldFocus) focusWithoutScrolling(button);
   return button;
  }
 };
}());
