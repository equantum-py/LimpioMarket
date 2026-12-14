const bannerUploadTypes = ["image/jpeg", "image/png", "image/webp"];
const bannerUploadMaxSize = 5 * 1024 * 1024;

const initBannerEditors = () => {
  document.querySelectorAll("[data-banner-editor]").forEach((root) => {
    if (root.dataset.bannerReady) return;
    root.dataset.bannerReady = "true";
    const placement = root.querySelector("[data-banner-placement]");
    const displayPlacement = () => {
      root.querySelectorAll("[data-banner-only-placement]").forEach((item) => {
        const active = placement && item.dataset.bannerOnlyPlacement === placement.value;
        item.hidden = !active;
        item.querySelectorAll("select").forEach((select) => { select.disabled = !active; });
      });
      const hints = {
        home_carousel: ["1920 × 600 px recomendado", "768 × 900 px recomendado"],
        home_secondary: ["1200 × 600 px recomendado", "768 × 900 px recomendado"],
        category: ["1200 × 600 px recomendado", "768 × 900 px recomendado"],
        store: ["1200 × 600 px recomendado", "768 × 900 px recomendado"],
        campaign: ["1200 × 600 px recomendado", "768 × 900 px recomendado"]
      };
      const sizes = hints[placement?.value] || hints.home_carousel;
      root.querySelector('[data-banner-size-hint="desktop"]').textContent = sizes[0];
      root.querySelector('[data-banner-size-hint="mobile"]').textContent = sizes[1];
    };
    placement?.addEventListener("change", displayPlacement);
    displayPlacement();
    ["desktop", "mobile"].forEach((type) => {
      const input = root.querySelector(`[data-banner-file="${type}"]`);
      const zone = root.querySelector(`[data-banner-dropzone="${type}"]`);
      const preview = root.querySelector(`[data-banner-preview="${type}"]`);
      const details = root.querySelector(`[data-banner-file-details="${type}"]`);
      const remove = root.querySelector(`[data-banner-remove="${type}"]`);
      const asset = root.querySelector(`[data-banner-asset="${type}"]`);
      if (!input || !zone || !preview) return;
      let objectUrl;
      const release = () => { if (objectUrl) URL.revokeObjectURL(objectUrl); objectUrl = null; };
      const showImage = (src, fileDetails) => {
        preview.replaceChildren();
        if (!src) { details.textContent = fileDetails || "Sin imagen seleccionada"; return; }
        const image = document.createElement("img");
        image.alt = "Vista previa de la imagen seleccionada";
        image.onload = () => {
          details.textContent = fileDetails + " · " + image.naturalWidth + " × " + image.naturalHeight + " px";
        };
        image.onerror = () => { details.textContent = "No se pudo previsualizar la imagen."; };
        image.src = src;
        preview.appendChild(image);
      };
      input.addEventListener("change", () => {
        release();
        const file = input.files?.[0];
        if (!file) return;
        if (!bannerUploadTypes.includes(file.type) || file.size > bannerUploadMaxSize || !file.size) {
          input.value = "";
          details.textContent = "Usá JPG, PNG o WebP de hasta 5 MB.";
          return;
        }
        if (remove) remove.checked = false;
        if (asset) asset.value = "";
        objectUrl = URL.createObjectURL(file);
        showImage(objectUrl, file.name + " · " + (file.size / 1024).toFixed(0) + " KB");
      });
      asset?.addEventListener("change", () => {
        if (!asset.value) return;
        input.value = "";
        release();
        if (remove) remove.checked = false;
        const option = asset.selectedOptions[0];
        showImage(option.dataset.preview || "", option.textContent.trim() + " · Biblioteca multimedia");
      });
      remove?.addEventListener("change", () => {
        if (!remove.checked) return;
        input.value = "";
        if (asset) asset.value = "";
        release();
        showImage("", "La imagen se quitará cuando guardes.");
      });
      zone.addEventListener("dragover", (event) => {
        if (input.disabled) return;
        event.preventDefault();
        zone.classList.add("is-dragover");
      });
      zone.addEventListener("dragleave", () => zone.classList.remove("is-dragover"));
      zone.addEventListener("drop", (event) => {
        if (input.disabled) return;
        event.preventDefault();
        zone.classList.remove("is-dragover");
        if (!event.dataTransfer?.files?.length) return;
        const transfer = new DataTransfer();
        transfer.items.add(event.dataTransfer.files[0]);
        input.files = transfer.files;
        input.dispatchEvent(new Event("change", { bubbles: true }));
      });
      zone.addEventListener("keydown", (event) => {
        if ((event.key === "Enter" || event.key === " ") && !input.disabled) {
          event.preventDefault();
          input.click();
        }
      });
      document.addEventListener("turbo:before-cache", release, { once: true });
    });
  });
};

const initBannerCarousels = () => {
  document.querySelectorAll("[data-banner-carousel]").forEach((track) => {
    if (track.dataset.carouselReady) return;
    track.dataset.carouselReady = "true";
    const slides = Array.from(track.querySelectorAll(".lm-commercial-banner"));
    if (slides.length < 2) return;
    let index = 0;
    let interval;
    const run = () => {
      if (document.hidden || track.matches(":hover") || track.contains(document.activeElement)) return;
      index = (index + 1) % slides.length;
      slides[index].scrollIntoView({ inline: "start", block: "nearest", behavior: "smooth" });
    };
    const start = () => {
      if (window.matchMedia("(prefers-reduced-motion: reduce)").matches || interval) return;
      interval = window.setInterval(run, 5000);
    };
    const stop = () => { if (interval) window.clearInterval(interval); interval = null; };
    track.addEventListener("pointerdown", stop, { passive: true });
    track.addEventListener("pointerup", start, { passive: true });
    document.addEventListener("turbo:before-cache", stop, { once: true });
    start();
  });
};

document.addEventListener("turbo:load", () => { initBannerEditors(); initBannerCarousels(); });
document.addEventListener("DOMContentLoaded", () => { initBannerEditors(); initBannerCarousels(); });
