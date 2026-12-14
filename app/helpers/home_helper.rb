module HomeHelper
  def guarani(amount) = "Gs. #{number_with_delimiter(amount, delimiter: ".")}"

  def shop_icon(name)
    path = {
      home: "M3 10 12 3l9 7v11h-7v-7h-4v7H3Z",
      grid: "M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z",
      shop: "M4 11v10h16V11M2 9l2-6h16l2 6q-2 5-5 1-2 4-5 0-3 4-5 0-3 4-5-1ZM9 21v-6h6v6",
      user: "M16 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0ZM4 21a8 7 0 0 1 16 0",
      heart: "M12 21 3 12C-2 5 7 0 12 6c5-6 14-1 9 6Z",
      bag: "M4 7h16l1 14H3ZM8 10V6a4 4 0 0 1 8 0v4",
      search: "M17 10a7 7 0 1 1-14 0 7 7 0 0 1 14 0Zm-2 5 6 6"
    }.fetch(name)
    tag.svg(viewBox: "0 0 24 24", fill: "none", stroke: "currentColor", width: 22, height: 22,
      "stroke-width": 1.8, "stroke-linejoin": "round", "stroke-linecap": "round", aria: {hidden: true}) { tag.path(d: path) }
  end
end
