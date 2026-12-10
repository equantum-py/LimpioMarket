class StoreDeliveryZone < ApplicationRecord
  belongs_to :store
  belongs_to :delivery_zone
end
