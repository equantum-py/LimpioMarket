class OrderTransition
  class InvalidTransition < StandardError; end

  def self.allowed(order)
    return [] if %w[delivered cancelled].include?(order.status)
    states = case order.status
    when "pending" then %w[confirmed cancelled]
    when "confirmed" then %w[preparing cancelled]
    when "preparing" then order.fulfillment == "pickup" ? %w[ready_for_pickup cancelled] : %w[in_transit cancelled]
    when "ready_for_pickup", "in_transit" then %w[delivered]
    else []
    end
    states
  end

  def self.call(order:, user:, to_status:)
    raise Pundit::NotAuthorizedError unless OrderPolicy.new(user, order).update?
    Order.transaction do
      order.lock!
      raise InvalidTransition unless allowed(order).include?(to_status)
      old_status = order.status
      if to_status == "cancelled"
        # Checkout already reduced stock; restore once with locked variants.
        order.order_items.order(:product_variant_id).each do |item|
          variant = ProductVariant.find(item.product_variant_id)
          variant.lock!
          before = variant.stock
          previous = ActiveSupport::IsolatedExecutionState[:limpiomarket_inventory_change]
          begin
            ActiveSupport::IsolatedExecutionState[:limpiomarket_inventory_change] = variant.id
            variant.update!(stock: before + item.quantity)
          ensure
            ActiveSupport::IsolatedExecutionState[:limpiomarket_inventory_change] = previous
          end
          InventoryMovement.create!(order: order, product_variant: variant, store: order.store, user: user,
            delta: item.quantity, stock_before: before, stock_after: variant.stock,
            reason: "order_cancel", note: "Cancelación de pedido ##{order.id}")
        end
      end
      order.update!(status: to_status)
      order.order_events.create!(user: user, from_status: old_status, to_status: to_status)
      order
    end
  end
end
