class AddShareMediaAssetToContentPages < ActiveRecord::Migration[8.1]
  def change
    add_reference :content_pages, :share_media_asset, foreign_key: {to_table: :media_assets}
  end
end
