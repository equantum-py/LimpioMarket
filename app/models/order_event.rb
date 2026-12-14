class OrderEvent < ApplicationRecord
  belongs_to :order
  belongs_to :user
  validates :from_status, :to_status, presence: true
end
