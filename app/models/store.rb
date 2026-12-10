class Store < ApplicationRecord
  enum :status, { pending: 0, approved: 1, suspended: 2 }, default: :pending
  has_many :store_memberships
  has_many :products
  has_many :orders
  has_many :store_delivery_zones
  validates :name, presence: true
end
