const installCmsSort = () => {
  document.querySelectorAll("[data-sortable-cms]").forEach((root) => {
    if (root.dataset.sortReady) return;
    root.dataset.sortReady = "true";
    let active = null;
    root.addEventListener("dragstart", (event) => {
      const row = event.target.closest("[data-sort-id]");
      if (!row) return;
      active = row;
      event.dataTransfer.effectAllowed = "move";
      event.dataTransfer.setData("text/plain", row.dataset.sortId);
      row.classList.add("is-dragging");
    });
    root.addEventListener("dragover", (event) => {
      const row = event.target.closest("[data-sort-id]");
      if (active && row && active.dataset.sortGroup === row.dataset.sortGroup) event.preventDefault();
    });
    root.addEventListener("drop", async (event) => {
      const target = event.target.closest("[data-sort-id]");
      if (!active || !target || active === target || active.dataset.sortGroup !== target.dataset.sortGroup) return;
      event.preventDefault();
      const group = active.dataset.sortGroup;
      const previousOrder = Array.from(root.querySelectorAll("[data-sort-id]")).map((row) => row.dataset.sortId);
      const targetRows = Array.from(root.querySelectorAll("[data-sort-id]")).filter((row) => row.dataset.sortGroup === group);
      const before = targetRows.indexOf(active) < targetRows.indexOf(target);
      target[before ? "after" : "before"](active);
      const ids = Array.from(root.querySelectorAll("[data-sort-id]")).filter((row) => row.dataset.sortGroup === group).map((row) => row.dataset.sortId);
      try {
        const response = await fetch(root.dataset.sortUrl, {
          method: "PATCH",
          credentials: "same-origin",
          headers: { "Content-Type": "application/json", Accept: "application/json",
            "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || "" },
          body: JSON.stringify({ ids, group })
        });
        if (!response.ok) throw new Error("No se pudo guardar el orden");
        window.location.reload();
      } catch (error) {
        const original = new Map(previousOrder.map((id, i) => [id, i]));
        const rows = Array.from(root.querySelectorAll("[data-sort-id]")).sort((a,b) => original.get(a.dataset.sortId) - original.get(b.dataset.sortId));
        rows.forEach((row) => root.appendChild(row));
        window.alert("No se pudo actualizar el orden. Probá nuevamente.");
      }
    });
    root.addEventListener("dragend", () => { if (active) active.classList.remove("is-dragging"); active = null; });
  });
};
document.addEventListener("turbo:load", installCmsSort);
document.addEventListener("DOMContentLoaded", installCmsSort);
