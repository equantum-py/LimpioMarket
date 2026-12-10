class CreateMarketplace < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :email, null: false, default: ""
      t.string :encrypted_password, null: false, default: ""
      t.string :reset_password_token
      t.datetime :reset_password_sent_at
      t.datetime :remember_created_at
      t.integer :role, null: false, default: 0
      t.timestamps
    end
    add_index :users, :email, unique: true
    add_index :users, :reset_password_token, unique: true
    add_check_constraint :users, "role IN (0,1,2)", name: "valid_user_role"
    create_table :stores do |t|
      t.string :name, null: false
      t.integer :status, null: false, default: 0
      t.integer :commission_bps, null: false, default: 0
      t.timestamps
    end
    add_check_constraint :stores, "status IN (0,1,2) AND commission_bps BETWEEN 0 AND 10000", name: "valid_store_settings"
    create_table :store_memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :store, null: false, foreign_key: true
      t.timestamps
    end
    add_index :store_memberships, [:user_id, :store_id], unique: true
    create_table :categories do |t|
      t.string :name, null: false
      t.timestamps
    end
    add_index :categories, :name, unique: true
    create_table :products do |t|
      t.references :store, null: false, foreign_key: true
      t.references :category, null: false, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.boolean :active, null: false, default: false
      t.timestamps
    end
    create_table :product_variants do |t|
      t.references :product, null: false, foreign_key: true
      t.string :sku, null: false
      t.jsonb :options, null: false, default: {}
      t.bigint :price_pyg, null: false
      t.integer :stock, null: false, default: 0
      t.timestamps
    end
    add_index :product_variants, [:product_id, :sku], unique: true
    add_check_constraint :product_variants, "price_pyg >= 0 AND stock >= 0", name: "nonnegative_inventory"
    create_table :delivery_zones do |t|
      t.string :name, null: false
      t.timestamps
    end
    add_index :delivery_zones, :name, unique: true
    create_table :store_delivery_zones do |t|
      t.references :store, null: false, foreign_key: true
      t.references :delivery_zone, null: false, foreign_key: true
      t.bigint :fee_pyg, null: false
      t.timestamps
    end
    add_index :store_delivery_zones, [:store_id, :delivery_zone_id], unique: true
    add_check_constraint :store_delivery_zones, "fee_pyg >= 0", name: "nonnegative_delivery_fee"
    create_table :checkouts do |t|
      t.references :user, null: false, foreign_key: true
      t.timestamps
    end
    create_table :orders do |t|
      t.references :checkout, null: false, foreign_key: true
      t.references :store, null: false, foreign_key: true
      t.string :status, null: false, default: "pending"
      t.string :fulfillment, null: false
      t.string :payment_method, null: false
      t.bigint :subtotal_pyg, null: false
      t.bigint :delivery_pyg, null: false
      t.bigint :commission_pyg, null: false
      t.timestamps
    end
    add_index :orders, [:checkout_id, :store_id], unique: true
    add_check_constraint :orders, "subtotal_pyg >= 0 AND delivery_pyg >= 0 AND commission_pyg BETWEEN 0 AND subtotal_pyg", name: "valid_order_amounts"
    create_table :order_items do |t|
      t.references :order, null: false, foreign_key: true
      t.references :product_variant, null: false, foreign_key: true
      t.integer :quantity, null: false
      t.bigint :unit_price_pyg, null: false
      t.string :product_name, null: false
      t.timestamps
    end
    add_check_constraint :order_items, "quantity > 0 AND unit_price_pyg >= 0", name: "valid_order_item"
  end
end
