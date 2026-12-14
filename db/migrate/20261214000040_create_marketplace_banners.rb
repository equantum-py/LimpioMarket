class CreateMarketplaceBanners < ActiveRecord::Migration[8.1]
  def change
    create_table :marketplace_banners do |t|
      t.string :title, null: false
      t.text :description
      t.string :button_label
      t.string :button_url
      t.string :placement, null: false, default: "home_carousel"
      t.bigint :category_id
      t.bigint :store_id
      t.integer :position, null: false, default: 0
      t.boolean :published, null: false, default: false
      t.datetime :starts_at
      t.datetime :ends_at
      t.references :updated_by, foreign_key: { to_table: :users }
      t.timestamps
    end
    add_foreign_key :marketplace_banners, :categories
    add_foreign_key :marketplace_banners, :stores
    add_index :marketplace_banners, [:placement, :position]
    add_check_constraint :marketplace_banners, "position >= 0", name: "banner_position_nonnegative"
    add_check_constraint :marketplace_banners, "ends_at IS NULL OR starts_at IS NULL OR ends_at > starts_at", name: "banner_valid_schedule"
  end
end
