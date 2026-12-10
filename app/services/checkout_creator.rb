class CheckoutCreator
  class InvalidPurchase < StandardError; end
  def self.call(user:, items:)
    raise InvalidPurchase unless user.customer? && items.present?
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
      variants.each do |v|
        raise InvalidPurchase unless v.product.active? && v.store.approved? && v.stock >= quantities.fetch(v.id)
      end
      checkout = user.checkouts.create!
      variants.group_by(&:store_id).each do |store_id, group|
        store = Store.find(store_id)
        subtotal = group.sum { |v| v.price_pyg * quantities.fetch(v.id) }
        order = checkout.orders.create!(store: store, fulfillment: "pickup", payment_method: "cash_on_delivery",
          subtotal_pyg: subtotal, delivery_pyg: 0, commission_pyg: (subtotal * store.commission_bps + 5000) / 10000)
        group.each do |v|
          qty = quantities.fetch(v.id)
          order.order_items.create!(product_variant: v, quantity: qty, unit_price_pyg: v.price_pyg, product_name: v.product.name)
          v.update!(stock: v.stock - qty)
        end
      end
      checkout
    end
  end
end
