const installSectionPicker = () => {
  document.querySelectorAll("[data-cms-section-picker]").forEach((root) => {
    if (root.dataset.pickerReady) return;
    root.dataset.pickerReady = "true";
    const kind = root.closest("form")?.querySelector("[name='home_section[kind]']");
    if (!kind) return;
    const refresh = () => {
      root.querySelectorAll("[data-picker-kind]").forEach((group) => {
        const visible = group.dataset.pickerKind === kind.value;
        group.hidden = !visible;
        group.querySelectorAll("select").forEach((select) => { select.disabled = !visible; });
      });
    };
    kind.addEventListener("change", () => {
      root.querySelectorAll("[data-picker-options]").forEach((select) => {
        Array.from(select.options).forEach((option) => { option.selected = false; });
      });
      refresh();
    });
    root.querySelectorAll("[data-picker-search]").forEach((search) => {
      const select = search.closest("[data-picker-kind]")?.querySelector("select");
      search.addEventListener("input", () => {
        const q = search.value.trim().toLocaleLowerCase();
        Array.from(select.options).forEach((option) => { option.hidden = !option.text.toLocaleLowerCase().includes(q); });
      });
    });
    refresh();
  });
};
document.addEventListener("turbo:load", installSectionPicker);
document.addEventListener("DOMContentLoaded", installSectionPicker);
