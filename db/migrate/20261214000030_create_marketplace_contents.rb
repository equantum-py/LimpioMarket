class CreateMarketplaceContents < ActiveRecord::Migration[8.1]
  def change
    create_table :marketplace_contents do |t|
      t.string :key, null: false
      t.string :title, null: false, default: ""
      t.text :body
      t.string :button_label
      t.string :button_url
      t.boolean :active, null: false, default: false
      t.integer :position, null: false, default: 0
      t.references :updated_by, foreign_key: {to_table: :users}
      t.timestamps
    end
    add_index :marketplace_contents, :key, unique: true
    add_check_constraint :marketplace_contents, "position >= 0", name: "marketplace_content_position_valid"
  end
end
