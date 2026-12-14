class AddMediaAssetToHomeSections < ActiveRecord::Migration[8.1]
  def change
    add_reference :home_sections, :media_asset, foreign_key: true
  end
end
