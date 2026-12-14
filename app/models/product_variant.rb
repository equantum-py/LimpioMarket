class ProductVariant < ApplicationRecord
  belongs_to :product
  belongs_to :store
  before_validation { self.store_id = product.store_id if product }
  validates :sku, presence: true, uniqueness: { scope: :product_id }
  validates :price_pyg, :stock, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
