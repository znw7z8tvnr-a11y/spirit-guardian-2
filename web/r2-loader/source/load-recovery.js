/* Manual recovery after Godot's own download attempts have failed. */
(function () {
 "use strict";
 let reloading = false;
 globalThis.SGLoadRecovery = {
  show(container) {
   if (!container) return null;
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
    reloading = true;
    button.disabled = true;
    button.textContent = "正在重新載入…";
    try { globalThis.location.reload(); }
    catch (_) {
     reloading = false;
     button.disabled = false;
     button.textContent = "重新載入";
     message.textContent = "目前無法重新載入，請使用瀏覽器的重新整理功能。";
    }
   });
   container.appendChild(message); container.appendChild(note); container.appendChild(button);
   return button;
  }
 };
}());
