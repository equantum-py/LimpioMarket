class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :product_variant
  belongs_to :store
  before_validation { self.store_id = order.store_id if order }
  validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :unit_price_pyg, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
