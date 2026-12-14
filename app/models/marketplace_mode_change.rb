class MarketplaceModeChange < ApplicationRecord
  belongs_to :user
  validates :enabled, inclusion: { in: [true, false] }
  validates :previous_enabled, inclusion: { in: [true, false] }
end
