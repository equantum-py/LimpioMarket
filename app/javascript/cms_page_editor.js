const escapeHtml = (s) => s.replace(/[&<>"']/g, (c) => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const setupEditors = () => {
  document.querySelectorAll("[data-cms-editor]").forEach((root) => {
    if (root.dataset.editorReady) return;
    root.dataset.editorReady = "true";
    const input = root.querySelector("[data-cms-editor-body]");
    const preview = root.querySelector("[data-cms-preview-panel]");
    root.querySelectorAll("[data-cms-format]").forEach((button) => button.addEventListener("click", () => {
      const type = button.dataset.cmsFormat;
      const start = input.selectionStart, end = input.selectionEnd;
      const selection = input.value.slice(start, end);
      let replacement = "";
      if (type === "ul") {
        replacement = "<ul><li>" + escapeHtml(selection || "Elemento") + "</li></ul>";
      } else if (type === "a") {
        const raw = window.prompt("Enlace interno (ejemplo: /#productos)", "/");
        if (raw === null) return;
        if (!/^\/(?!\/)[^\r\n]*$/.test(raw)) { window.alert("Ingresá una ruta interna que comience con /."); return; }
        replacement = '<a href="' + escapeHtml(raw) + '">' + escapeHtml(selection || "Enlace") + "</a>";
      } else if (["h2","h3","strong","em"].includes(type)) {
        replacement = "<" + type + ">" + escapeHtml(selection || "Texto") + "</" + type + ">";
      }
      input.setRangeText(replacement, start, end, "end");
      input.focus();
      input.dispatchEvent(new Event("input", { bubbles: true }));
    }));
    root.querySelector("[data-cms-preview]")?.addEventListener("click", () => {
      const opening = preview.hidden;
      preview.hidden = !opening;
      if (!opening) return;
      const safe = new DOMParser().parseFromString(input.value, "text/html");
      safe.querySelectorAll("script,style,iframe,object,embed,form,svg,math,link,meta").forEach((node) => node.remove());
      safe.querySelectorAll("*").forEach((node) => {
        Array.from(node.attributes).forEach((a) => {
          if (!["href","src","alt","title"].includes(a.name) ||
            (["href","src"].includes(a.name) && !a.value.startsWith("/") && !a.value.startsWith("#"))) node.removeAttribute(a.name);
        });
      });
      preview.replaceChildren(...Array.from(safe.body.childNodes).map((node) => document.importNode(node, true)));
    });
  });
};
document.addEventListener("turbo:load", setupEditors);
document.addEventListener("DOMContentLoaded", setupEditors);
