module AdminUiHelper
  ICONS = {
    home: %q(<path d="m3 10 9-7 9 7v10a1 1 0 0 1-1 1h-5v-7H9v7H4a1 1 0 0 1-1-1z"/>),
    store: %q(<path d="M3 9h18l-2-5H5L3 9Zm1 0v11h16V9M9 20v-7h6v7"/>),
    box: %q(<path d="m3 7 9-4 9 4v10l-9 4-9-4zM3 7l9 4 9-4m0 4v10"/>),
    layers: %q(<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/>),
    inventory: %q(<path d="M4 7h16v14H4zM3 3h18v4H3zM9 12h6"/>),
    order: %q(<path d="M5 3h14v18l-3-2-4 2-4-2-3 2zM9 8h6M9 12h6"/>),
    users: %q(<circle cx="9" cy="8" r="3"/><path d="M3 21v-3a6 6 0 0 1 12 0v3M17 8a3 3 0 0 1 0 6m2 2a5 5 0 0 1 2 4v1"/>),
    money: %q(<rect x="2" y="5" width="20" height="14" rx="2"/><circle cx="12" cy="12" r="3"/><path d="M6 12h.01M18 12h.01"/>),
    chart: %q(<path d="M3 20V4M3 20h18M7 16l4-5 4 2 5-8"/>),
    settings: %q(<circle cx="12" cy="12" r="3"/><path d="M12 2v3m0 14v3M2 12h3m14 0h3M4.9 4.9 7 7m10 10 2.1 2.1m0-14.2L17 7M7 17l-2.1 2.1"/>),
    external: %q(<path d="M14 4h6v6m0-6-9 9M20 14v6H4V4h6"/>),
    logout: %q(<path d="M10 17l5-5-5-5M15 12H3M12 3h7a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2h-7"/>)
  }.freeze
  def admin_icon(name)
    content_tag(:svg, ICONS.fetch(name).html_safe, viewBox: "0 0 24 24", width: 19, height: 19, fill: "none", stroke: "currentColor", "stroke-width": 1.7, "stroke-linecap": "round", "stroke-linejoin": "round", "aria-hidden": "true")
  end

  def admin_nav_link(title, path, icon, active: false)
    link_to path, class: "workspace-nav-link#{' is-current' if active}", aria: (active ? {current: "page"} : {}) do
      safe_join([admin_icon(icon), content_tag(:span, title, class: "workspace-nav-label")])
    end
  end

  def admin_status(value)
    css = case value.to_s
    when "approved", "active", "delivered" then "is-success"
    when "pending", "preparing", "confirmed", "ready_for_pickup" then "is-warning"
    when "suspended", "cancelled", "empty", "out_of_stock" then "is-danger"
    else "is-neutral"
    end
    content_tag(:span, value.to_s.humanize, class: "workspace-badge #{css}")
  end

  def admin_money(amount)
    "Gs. #{number_with_delimiter(amount.to_i, delimiter: '.')}"
  end

  def admin_percentage(numerator, denominator)
    denominator.to_i.zero? ? "0 %" : number_to_percentage(100.0 * numerator / denominator, precision: 1)
  end
end
