let dispose = () => {}
document.addEventListener("turbo:before-cache", () => dispose())
document.addEventListener("turbo:load", () => {
  dispose()
  const root = document.querySelector(".lm-shop")
  if (!root) return
  const controller = new AbortController()
  const {signal} = controller
  const timers = []
  let delay, request
  const form = root.querySelector(".finder")
  const results = form.querySelector(".suggest")
  const clear = () => {
    clearTimeout(delay)
    request?.abort()
    form.removeAttribute("aria-busy")
    results.replaceChildren()
    results.hidden = true
  }
  dispose = () => {
    controller.abort()
    timers.forEach(clearInterval)
    clear()
  }
  form.addEventListener("input", () => {
    clear()
    const value = form.elements.q.value.trim()
    if (!value) return
    form.setAttribute("aria-busy","true")
    results.hidden = false
    delay = setTimeout(async () => {
      const current = request = new AbortController()
      try {
        const response = await fetch("/sugerencias?q=" + encodeURIComponent(value), {signal:current.signal})
        if (!response.ok) throw new Error()
        const rows = await response.json()
        if (current.signal.aborted) return
        for (const [label, path] of rows) {
          const link = document.createElement("a")
          link.textContent = label
          link.href = path
          results.append(link)
        }
        if (!rows.length) results.textContent = "Sin coincidencias"
      } catch {
        if (!current.signal.aborted) results.textContent = "Presioná Enter para buscar"
      } finally {
        if (!current.signal.aborted) form.removeAttribute("aria-busy")
      }
    },220)
  },{signal})
  document.addEventListener("click", e => {
    if (!form.contains(e.target)) clear()
    const account = e.target.closest("[data-account]")
    root.querySelectorAll("header details").forEach(el => {
      if (account && el.matches(".profile")) el.open = !el.open
      else if (!el.contains(e.target)) el.open = false
    })
    const thumb = e.target.closest("[data-thumb]")
    if (thumb) root.querySelectorAll("[data-zoom] img, dialog img").forEach(i => i.src = thumb.querySelector("img").src)
    if (e.target.closest("[data-zoom]")) root.querySelector("dialog").showModal()
  },{signal})
  document.addEventListener("keydown", e => {
    if (e.key === "Escape") {
      clear()
      root.querySelectorAll("header details").forEach(el => el.open = false)
    }
  },{signal})
  root.querySelectorAll(".slides").forEach(group => {
    const slides = group.querySelectorAll("article")
    if (slides.length < 2) return
    const [prev,toggle,next] = group.querySelectorAll(".controls button")
    let index = 0, paused = matchMedia("(prefers-reduced-motion:reduce)").matches
    const update = () => toggle.textContent = paused ? "Reanudar" : "Pausar"
    const move = delta => {
      slides[index].hidden = true
      index = (index+delta+slides.length)%slides.length
      slides[index].hidden = false
    }
    update()
    toggle.onclick = () => { paused = !paused; update() }
    prev.onclick = () => move(-1)
    next.onclick = () => move(1)
    timers.push(setInterval(() => {
      if (!paused && !document.hidden && !group.matches(":hover,:focus-within")) move(1)
    },6000))
  })
})
