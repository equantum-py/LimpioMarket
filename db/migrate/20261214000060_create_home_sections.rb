class CreateHomeSections < ActiveRecord::Migration[8.1]
  def change
    create_table :home_sections do |t|
      t.string :kind, null: false
      t.string :title, null: false, default: ""
      t.text :description
      t.boolean :published, null: false, default: false
      t.integer :position, null: false, default: 0
      t.integer :item_limit, null: false, default: 8
      t.jsonb :selected_ids, null: false, default: []
      t.references :updated_by, foreign_key: { to_table: :users }
      t.timestamps
    end
    add_index :home_sections, [:position, :id]
    add_check_constraint :home_sections, "item_limit BETWEEN 1 AND 24", name: "home_sections_item_limit"
    add_check_constraint :home_sections, "position >= 0", name: "home_sections_position_nonnegative"
  end
end
