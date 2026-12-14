const bannerUploadTypes = ["image/jpeg", "image/png", "image/webp"];
const bannerUploadMaxSize = 5 * 1024 * 1024;

const initBannerEditors = () => {
  document.querySelectorAll("[data-banner-editor]").forEach((root) => {
    if (root.dataset.bannerReady) return;
    root.dataset.bannerReady = "true";
    const form = root.querySelector("form");
    form?.addEventListener("submit", (event) => {
      const file = root.querySelector('[data-banner-file="desktop"]');
      const library = root.querySelector('[data-banner-asset="desktop"]');
      const removal = root.querySelector('[data-banner-remove="desktop"]');
      const existing = root.querySelector('[data-banner-preview="desktop"] img');
      const hasDesktop = Boolean(file?.files?.length || library?.value ||
        (existing && !removal?.checked));
      if (hasDesktop) return;
      event.preventDefault();
      let warning = root.querySelector("[data-banner-upload-warning]");
      if (!warning) {
        warning = document.createElement("p");
        warning.setAttribute("role", "alert");
        warning.dataset.bannerUploadWarning = "true";
        warning.className = "lm-banner-errors";
        form.querySelector(".lm-banner-upload-grid")?.before(warning);
      }
      warning.textContent = "Seleccioná una imagen Desktop antes de publicar.";
      root.querySelector('[data-banner-dropzone="desktop"]')?.focus();
    });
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
      const replace = root.querySelector(`[data-banner-replace="${type}"]`);
      replace?.addEventListener("click", () => { if (!input.disabled) input.click(); });
      const asset = root.querySelector(`[data-banner-asset="${type}"]`);
      const libraryOpen = root.querySelector(`[data-banner-library-open="${type}"]`);
      const libraryDialog = root.querySelector(`[data-banner-library-dialog="${type}"]`);
      const gallery = root.querySelector(`[data-banner-library-gallery="${type}"]`);
      if (!input || !zone || !preview) return;
      let objectUrl;
      const initialImage = preview.querySelector("img");
      if (initialImage) {
        const currentName = details.textContent.trim();
        const bytes = Number(details.dataset.currentBytes || 0);
        const decorateDetails = () => {
          details.textContent = [currentName, bytes ? (bytes / 1024).toFixed(0) + " KB" : "", initialImage.naturalWidth ? initialImage.naturalWidth + " × " + initialImage.naturalHeight + " px" : ""].filter(Boolean).join(" · ");
        };
        if (initialImage.complete) decorateDetails();
        else initialImage.addEventListener("load", decorateDetails, { once: true });
      }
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
      if (asset && libraryDialog && gallery && libraryOpen) {
        Array.from(asset.options).filter((option) => option.value && option.dataset.preview).forEach((option) => {
          const button = document.createElement("button");
          button.type = "button";
          button.className = "lm-banner-library-choice";
          button.setAttribute("aria-label", "Elegir " + option.textContent.trim());
          const thumb = document.createElement("img");
          thumb.src = option.dataset.preview;
          thumb.alt = "";
          thumb.loading = "lazy";
          const label = document.createElement("span");
          label.textContent = option.textContent.trim();
          button.append(thumb, label);
          button.addEventListener("click", () => {
            asset.value = option.value;
            asset.dispatchEvent(new Event("change", { bubbles: true }));
            libraryDialog.close();
          });
          gallery.appendChild(button);
        });
        asset.hidden = true;
        libraryOpen.addEventListener("click", () => libraryDialog.showModal());
        root.querySelector(`[data-banner-library-close="${type}"]`)?.addEventListener("click", () => libraryDialog.close());
      }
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

// La tienda pública ya administra el carrusel en storefront.js.
document.addEventListener("turbo:load", () => { initBannerEditors(); });
document.addEventListener("DOMContentLoaded", () => { initBannerEditors(); });
