class ProductVariant < ApplicationRecord
  store_accessor :options, :brand
  belongs_to :product
  belongs_to :store
  has_many :inventory_movements, dependent: :restrict_with_error

  before_validation { self.store_id = product.store_id if product }

  validates :sku, presence: true, uniqueness: { scope: :product_id }
  validates :price_pyg, :stock, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :stock_managed_by_inventory_service, on: :update

  private

  def stock_managed_by_inventory_service
    return unless will_save_change_to_stock?
    return if stock_change_authorized?
    errors.add(:stock, "debe actualizarse mediante un movimiento de inventario")
  end

  def stock_change_authorized?
    inventory_change = ActiveSupport::IsolatedExecutionState[:limpiomarket_inventory_change]
    inventory_change == id
  end
end
