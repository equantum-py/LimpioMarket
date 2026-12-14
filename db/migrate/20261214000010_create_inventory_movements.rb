class CreateInventoryMovements < ActiveRecord::Migration[8.1]
  def change
    create_table :inventory_movements do |t|
      t.references :product_variant, null: false, foreign_key: true
      t.references :store, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.integer :delta, null: false
      t.integer :stock_before, null: false
      t.integer :stock_after, null: false
      t.string :reason, null: false
      t.string :note, limit: 500
      t.timestamps
    end
    add_check_constraint :inventory_movements, "delta <> 0 AND stock_before >= 0 AND stock_after >= 0 AND stock_after = stock_before + delta", name: "valid_inventory_movement"
    add_foreign_key :inventory_movements, :product_variants,
      column: [:product_variant_id, :store_id], primary_key: [:id, :store_id],
      name: "fk_inventory_variant_store"
  end
end
