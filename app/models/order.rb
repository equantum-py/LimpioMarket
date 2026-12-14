class Order < ApplicationRecord
  STATUSES = %w[pending confirmed preparing ready_for_pickup in_transit delivered cancelled].freeze
  belongs_to :checkout
  belongs_to :store
  has_many :order_items
  has_many :order_events, dependent: :restrict_with_error
  validates :status, inclusion: { in: STATUSES }
  def total_pyg = subtotal_pyg + delivery_pyg
  def net_pyg = total_pyg - commission_pyg
end
