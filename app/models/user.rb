class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable
  enum :role, { customer: 0, seller: 1, super_admin: 2 }, default: :customer
  has_many :store_memberships
  has_many :stores, through: :store_memberships
  has_many :checkouts
end
