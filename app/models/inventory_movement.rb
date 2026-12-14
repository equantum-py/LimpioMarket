class InventoryMovement < ApplicationRecord
  belongs_to :product_variant
  belongs_to :store
  belongs_to :user
  belongs_to :order, optional: true
  REASONS = %w[restock correction return damaged order_cancel].freeze
  validates :reason, inclusion: { in: REASONS }
  validates :delta, numericality: { only_integer: true, other_than: 0 }
  validates :stock_before, :stock_after, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :note, length: { maximum: 500 }
  validate :store_matches_variant
  validate :order_matches_store
  private
  def store_matches_variant
    errors.add(:store, "no coincide con la variante") if product_variant && store_id != product_variant.store_id
  end
  def order_matches_store
    errors.add(:order, "no corresponde al comercio") if order && order.store_id != store_id
  end
end
