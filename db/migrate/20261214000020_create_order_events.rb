class CreateOrderEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :order_events do |t|
      t.references :order, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :from_status, null: false
      t.string :to_status, null: false
      t.timestamps
    end
    add_index :order_events, [:order_id, :created_at]
    add_reference :inventory_movements, :order, foreign_key: true, index: false
    add_index :inventory_movements, [:order_id, :product_variant_id, :reason], unique: true,
      where: "order_id IS NOT NULL AND reason = 'order_cancel'",
      name: "index_unique_order_cancel_restock"
    change_column_null :orders, :status, false
  end
end
