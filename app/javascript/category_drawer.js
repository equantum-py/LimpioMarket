// Accessible off-canvas category navigation shared by mobile and desktop.
const initCategoryDrawer = () => {
  const drawer = document.querySelector("#lm-category-drawer");
  const overlay = document.querySelector("[data-category-overlay]");
  if (!drawer || !overlay || drawer.dataset.bound === "1") return;
  drawer.dataset.bound = "1";
  const triggers = [...document.querySelectorAll("[data-category-open]")];
  const close = () => {
    drawer.classList.remove("is-open");
    drawer.setAttribute("aria-hidden", "true");
    drawer.inert = true;
    overlay.hidden = true;
    document.body.classList.remove("lm-category-lock");
    triggers.forEach(trigger => trigger.setAttribute("aria-expanded", "false"));
    if (drawer.dataset.lastTrigger) {
      const target = triggers.find(trigger => trigger.dataset.drawerId === drawer.dataset.lastTrigger);
      target?.focus();
    }
  };
  triggers.forEach((trigger, index) => {
    trigger.dataset.drawerId = String(index);
    trigger.addEventListener("click", () => {
      drawer.dataset.lastTrigger = String(index);
      drawer.classList.add("is-open");
      drawer.setAttribute("aria-hidden", "false");
      drawer.inert = false;
      overlay.hidden = false;
      document.body.classList.add("lm-category-lock");
      triggers.forEach(button => button.setAttribute("aria-expanded", "true"));
      drawer.querySelector("[data-category-close]")?.focus();
    });
  });
  drawer.querySelector("[data-category-close]")?.addEventListener("click", close);
  overlay.addEventListener("click", close);
  document.addEventListener("keydown", event => {
    if (!drawer.classList.contains("is-open")) return;
    if (event.key === "Escape") close();
    if (event.key !== "Tab") return;
    const focusable = [...drawer.querySelectorAll("a,button,summary")].filter(el => el.getClientRects().length > 0);
    if (!focusable.length) return;
    const first = focusable[0], last = focusable[focusable.length - 1];
    if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last.focus(); }
    if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first.focus(); }
  });
};
document.addEventListener("turbo:load", initCategoryDrawer);
document.addEventListener("DOMContentLoaded", initCategoryDrawer);
