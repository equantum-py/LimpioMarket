class CheckoutCreator
  class InvalidPurchase < StandardError; end

  def self.call(user:, items:)
    raise InvalidPurchase unless user.customer? && items.present?
    expected = items.to_h { |i| [(i[:variant_id] || i["variant_id"]).to_s, i[:expected_price]] }
    quantities = Hash.new(0)
    items.each do |item|
      id = item[:variant_id] || item["variant_id"]
      qty = item[:quantity] || item["quantity"]
      raise InvalidPurchase unless id.to_s.match?(/\A[1-9][0-9]*\z/) && qty.to_s.match?(/\A[1-9][0-9]*\z/)
      quantities[id.to_i] += qty.to_i
    end

    ActiveRecord::Base.transaction do
      variants = ProductVariant.where(id: quantities.keys).order(:id).lock.to_a
      raise InvalidPurchase unless variants.size == quantities.size
      variants.each do |variant|
        price = expected[variant.id.to_s]
        raise InvalidPurchase if price && price != variant.price_pyg.to_s
        raise InvalidPurchase unless Category.visible.exists?(variant.product.category_id)
        raise InvalidPurchase unless variant.product.active? && variant.store.approved? && variant.stock >= quantities.fetch(variant.id)
      end

      checkout = user.checkouts.create!
      variants.group_by(&:store_id).each do |store_id, group|
        store = Store.find(store_id)
        subtotal = group.sum { |variant| variant.price_pyg * quantities.fetch(variant.id) }
        order = checkout.orders.create!(
          store: store, fulfillment: "pickup", payment_method: "cash_on_delivery",
          subtotal_pyg: subtotal, delivery_pyg: 0,
          commission_pyg: (subtotal * store.commission_bps + 5000) / 10000
        )
        group.each do |variant|
          quantity = quantities.fetch(variant.id)
          order.order_items.create!(
            product_variant: variant, quantity: quantity,
            unit_price_pyg: variant.price_pyg, product_name: variant.product.name
          )
          previous_scope = ActiveSupport::IsolatedExecutionState[:limpiomarket_inventory_change]
          begin
            ActiveSupport::IsolatedExecutionState[:limpiomarket_inventory_change] = variant.id
            variant.update!(stock: variant.stock - quantity)
          ensure
            ActiveSupport::IsolatedExecutionState[:limpiomarket_inventory_change] = previous_scope
          end
        end
      end
      checkout
    end
  end
end
