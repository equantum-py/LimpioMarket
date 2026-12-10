class EnforceStoreIntegrity < ActiveRecord::Migration[8.1]
  def up
    add_reference :product_variants, :store, foreign_key: true
    add_reference :order_items, :store, foreign_key: true
    execute "UPDATE product_variants v SET store_id = p.store_id FROM products p WHERE p.id = v.product_id"
    execute "UPDATE order_items i SET store_id = o.store_id FROM orders o WHERE o.id = i.order_id"
    change_column_null :product_variants, :store_id, false
    change_column_null :order_items, :store_id, false
    add_index :products, [:id, :store_id], unique: true
    add_index :product_variants, [:id, :store_id], unique: true
    add_index :orders, [:id, :store_id], unique: true
    add_foreign_key :product_variants, :products, column: [:product_id, :store_id], primary_key: [:id, :store_id], name: "fk_variant_product_store"
    add_foreign_key :order_items, :orders, column: [:order_id, :store_id], primary_key: [:id, :store_id], name: "fk_item_order_store"
    add_foreign_key :order_items, :product_variants, column: [:product_variant_id, :store_id], primary_key: [:id, :store_id], name: "fk_item_variant_store"
  end
  def down
    remove_foreign_key :order_items, name: "fk_item_variant_store"
    remove_foreign_key :order_items, name: "fk_item_order_store"
    remove_foreign_key :product_variants, name: "fk_variant_product_store"
    remove_index :orders, [:id, :store_id]
    remove_index :product_variants, [:id, :store_id]
    remove_index :products, [:id, :store_id]
    remove_reference :order_items, :store, foreign_key: true
    remove_reference :product_variants, :store, foreign_key: true
  end
end
