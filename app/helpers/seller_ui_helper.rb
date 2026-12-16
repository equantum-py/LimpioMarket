module SellerUiHelper
  STATUS_NAMES = {
    "pending" => "Nuevo", "confirmed" => "Confirmado", "preparing" => "En preparación",
    "ready_for_pickup" => "Listo para retirar", "in_transit" => "En camino",
    "delivered" => "Entregado", "cancelled" => "Cancelado"
  }.freeze

  ACTION_NAMES = {
    "confirmed" => "Confirmar", "preparing" => "Preparar",
    "ready_for_pickup" => "Listo para retirar", "in_transit" => "Enviar",
    "delivered" => "Entregado"
  }.freeze

  def seller_order_status(status)
    STATUS_NAMES.fetch(status.to_s, status.to_s.humanize)
  end

  def seller_next_order_status(order)
    OrderTransition.allowed(order).find { |status| status != "cancelled" }
  end

  def seller_order_action(status)
    ACTION_NAMES.fetch(status, status.humanize)
  end
end
