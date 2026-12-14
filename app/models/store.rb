class Store < ApplicationRecord
  has_one_attached :logo
  has_one_attached :cover
  validates :address, :contact, :opening_hours, length: { maximum: 200 }
  validates :description, length: { maximum: 1600 }
  enum :status, { pending: 0, approved: 1, suspended: 2 }, default: :pending
  has_many :store_memberships
  has_many :products
  has_many :orders
  has_many :store_delivery_zones
  validates :name, presence: true
end
