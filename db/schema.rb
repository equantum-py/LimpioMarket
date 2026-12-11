# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_10_000200) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "categories", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_categories_on_name", unique: true
  end

  create_table "checkouts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_checkouts_on_user_id"
  end

  create_table "delivery_zones", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_delivery_zones_on_name", unique: true
  end

  create_table "order_items", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.bigint "product_variant_id", null: false
    t.integer "quantity", null: false
    t.bigint "unit_price_pyg", null: false
    t.string "product_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "store_id", null: false
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["product_variant_id"], name: "index_order_items_on_product_variant_id"
    t.index ["store_id"], name: "index_order_items_on_store_id"
    t.check_constraint "quantity > 0 AND unit_price_pyg >= 0", name: "valid_order_item"
  end

  create_table "orders", force: :cascade do |t|
    t.bigint "checkout_id", null: false
    t.bigint "store_id", null: false
    t.string "status", default: "pending", null: false
    t.string "fulfillment", null: false
    t.string "payment_method", null: false
    t.bigint "subtotal_pyg", null: false
    t.bigint "delivery_pyg", null: false
    t.bigint "commission_pyg", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["checkout_id", "store_id"], name: "index_orders_on_checkout_id_and_store_id", unique: true
    t.index ["checkout_id"], name: "index_orders_on_checkout_id"
    t.index ["id", "store_id"], name: "index_orders_on_id_and_store_id", unique: true
    t.index ["store_id"], name: "index_orders_on_store_id"
    t.check_constraint "subtotal_pyg >= 0 AND delivery_pyg >= 0 AND commission_pyg >= 0 AND commission_pyg <= subtotal_pyg", name: "valid_order_amounts"
  end

  create_table "product_variants", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.string "sku", null: false
    t.jsonb "options", default: {}, null: false
    t.bigint "price_pyg", null: false
    t.integer "stock", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "store_id", null: false
    t.index ["id", "store_id"], name: "index_product_variants_on_id_and_store_id", unique: true
    t.index ["product_id", "sku"], name: "index_product_variants_on_product_id_and_sku", unique: true
    t.index ["product_id"], name: "index_product_variants_on_product_id"
    t.index ["store_id"], name: "index_product_variants_on_store_id"
    t.check_constraint "price_pyg >= 0 AND stock >= 0", name: "nonnegative_inventory"
  end

  create_table "products", force: :cascade do |t|
    t.bigint "store_id", null: false
    t.bigint "category_id", null: false
    t.string "name", null: false
    t.text "description"
    t.boolean "active", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_products_on_category_id"
    t.index ["id", "store_id"], name: "index_products_on_id_and_store_id", unique: true
    t.index ["store_id"], name: "index_products_on_store_id"
  end

  create_table "store_delivery_zones", force: :cascade do |t|
    t.bigint "store_id", null: false
    t.bigint "delivery_zone_id", null: false
    t.bigint "fee_pyg", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["delivery_zone_id"], name: "index_store_delivery_zones_on_delivery_zone_id"
    t.index ["store_id", "delivery_zone_id"], name: "index_store_delivery_zones_on_store_id_and_delivery_zone_id", unique: true
    t.index ["store_id"], name: "index_store_delivery_zones_on_store_id"
    t.check_constraint "fee_pyg >= 0", name: "nonnegative_delivery_fee"
  end

  create_table "store_memberships", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "store_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["store_id"], name: "index_store_memberships_on_store_id"
    t.index ["user_id", "store_id"], name: "index_store_memberships_on_user_id_and_store_id", unique: true
    t.index ["user_id"], name: "index_store_memberships_on_user_id"
  end

  create_table "stores", force: :cascade do |t|
    t.string "name", null: false
    t.integer "status", default: 0, null: false
    t.integer "commission_bps", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.check_constraint "(status = ANY (ARRAY[0, 1, 2])) AND commission_bps >= 0 AND commission_bps <= 10000", name: "valid_store_settings"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "role", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.check_constraint "role = ANY (ARRAY[0, 1, 2])", name: "valid_user_role"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "checkouts", "users"
  add_foreign_key "order_items", "orders"
  add_foreign_key "order_items", "orders", column: ["order_id", "store_id"], primary_key: ["id", "store_id"], name: "fk_item_order_store"
  add_foreign_key "order_items", "product_variants"
  add_foreign_key "order_items", "product_variants", column: ["product_variant_id", "store_id"], primary_key: ["id", "store_id"], name: "fk_item_variant_store"
  add_foreign_key "order_items", "stores"
  add_foreign_key "orders", "checkouts"
  add_foreign_key "orders", "stores"
  add_foreign_key "product_variants", "products"
  add_foreign_key "product_variants", "products", column: ["product_id", "store_id"], primary_key: ["id", "store_id"], name: "fk_variant_product_store"
  add_foreign_key "product_variants", "stores"
  add_foreign_key "products", "categories"
  add_foreign_key "products", "stores"
  add_foreign_key "store_delivery_zones", "delivery_zones"
  add_foreign_key "store_delivery_zones", "stores"
  add_foreign_key "store_memberships", "stores"
  add_foreign_key "store_memberships", "users"
end
