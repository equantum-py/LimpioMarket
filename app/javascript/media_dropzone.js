const setupMediaDropzones = () => {
  document.querySelectorAll("input.workspace-drop-target[type=file]").forEach((input) => {
    if (input.dataset.dropReady) return;
    input.dataset.dropReady = "true";
    const preview = input.closest("form")?.querySelector("[data-media-preview]");
    let objectUrls = [];
    const cleanup = () => { objectUrls.forEach((url) => URL.revokeObjectURL(url)); objectUrls = []; };
    const showPreviews = () => {
      cleanup();
      if (!preview) return;
      preview.replaceChildren();
      const files = Array.from(input.files || []).slice(0, 10);
      if (!files.length) { preview.textContent = "No se seleccionaron imágenes."; return; }
      files.forEach((file) => {
        const item = document.createElement("div");
        item.className = "workspace-media-upload-item";
        if (file.type.startsWith("image/")) {
          const picture = document.createElement("img");
          const url = URL.createObjectURL(file);
          objectUrls.push(url);
          picture.src = url;
          picture.alt = "";
          item.appendChild(picture);
        }
        const name = document.createElement("span");
        name.textContent = file.name;
        item.appendChild(name);
        preview.appendChild(item);
      });
    };
    input.addEventListener("dragover", (e) => { e.preventDefault(); input.classList.add("is-drop-hover"); });
    input.addEventListener("dragleave", () => input.classList.remove("is-drop-hover"));
    input.addEventListener("drop", (e) => {
      e.preventDefault();
      input.classList.remove("is-drop-hover");
      if (!e.dataTransfer?.files?.length) return;
      const transfer = new DataTransfer();
      Array.from(e.dataTransfer.files).slice(0, 10).forEach((file) => transfer.items.add(file));
      input.files = transfer.files;
      input.dispatchEvent(new Event("change", { bubbles: true }));
    });
    input.addEventListener("change", showPreviews);
    document.addEventListener("turbo:before-cache", cleanup, { once: true });
  });
};
document.addEventListener("turbo:load", setupMediaDropzones);
document.addEventListener("DOMContentLoaded", setupMediaDropzones);
