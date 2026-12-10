class Product < ApplicationRecord
  belongs_to :store
  belongs_to :category
  has_many :product_variants
  has_many_attached :images
  validates :name, presence: true
end
