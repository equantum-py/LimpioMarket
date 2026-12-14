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

ActiveRecord::Schema[8.1].define(version: 2026_12_14_195000) do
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
    t.bigint "parent_id"
    t.integer "position", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.index ["name"], name: "index_categories_on_name", unique: true
    t.index ["parent_id"], name: "index_categories_on_parent_id"
    t.check_constraint "\"position\" >= 0", name: "nonnegative_category_position"
    t.check_constraint "parent_id IS NULL OR parent_id <> id", name: "category_cannot_parent_itself"
  end

  create_table "checkouts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_checkouts_on_user_id"
  end

  create_table "content_pages", force: :cascade do |t|
    t.string "title", null: false
    t.string "slug", null: false
    t.text "body"
    t.string "seo_title"
    t.string "meta_description"
    t.boolean "published", default: false, null: false
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "share_media_asset_id"
    t.index ["share_media_asset_id"], name: "index_content_pages_on_share_media_asset_id"
    t.index ["slug"], name: "index_content_pages_on_slug", unique: true
    t.index ["updated_by_id"], name: "index_content_pages_on_updated_by_id"
  end

  create_table "delivery_zones", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_delivery_zones_on_name", unique: true
  end

  create_table "home_sections", force: :cascade do |t|
    t.string "kind", null: false
    t.string "title", default: "", null: false
    t.text "description"
    t.boolean "published", default: false, null: false
    t.integer "position", default: 0, null: false
    t.integer "item_limit", default: 8, null: false
    t.jsonb "selected_ids", default: [], null: false
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "media_asset_id"
    t.index ["media_asset_id"], name: "index_home_sections_on_media_asset_id"
    t.index ["position", "id"], name: "index_home_sections_on_position_and_id"
    t.index ["updated_by_id"], name: "index_home_sections_on_updated_by_id"
    t.check_constraint "\"position\" >= 0", name: "home_sections_position_nonnegative"
    t.check_constraint "item_limit >= 1 AND item_limit <= 24", name: "home_sections_item_limit"
  end

  create_table "inventory_movements", force: :cascade do |t|
    t.bigint "product_variant_id", null: false
    t.bigint "store_id", null: false
    t.bigint "user_id", null: false
    t.integer "delta", null: false
    t.integer "stock_before", null: false
    t.integer "stock_after", null: false
    t.string "reason", null: false
    t.string "note", limit: 500
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "order_id"
    t.index ["order_id", "product_variant_id", "reason"], name: "index_unique_order_cancel_restock", unique: true, where: "((order_id IS NOT NULL) AND ((reason)::text = 'order_cancel'::text))"
    t.index ["product_variant_id"], name: "index_inventory_movements_on_product_variant_id"
    t.index ["store_id"], name: "index_inventory_movements_on_store_id"
    t.index ["user_id"], name: "index_inventory_movements_on_user_id"
    t.check_constraint "delta <> 0 AND stock_before >= 0 AND stock_after >= 0 AND stock_after = (stock_before + delta)", name: "valid_inventory_movement"
  end

  create_table "marketplace_banners", force: :cascade do |t|
    t.string "title", null: false
    t.text "description"
    t.string "button_label"
    t.string "button_url"
    t.string "placement", default: "home_carousel", null: false
    t.bigint "category_id"
    t.bigint "store_id"
    t.integer "position", default: 0, null: false
    t.boolean "published", default: false, null: false
    t.datetime "starts_at"
    t.datetime "ends_at"
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["placement", "position"], name: "index_marketplace_banners_on_placement_and_position"
    t.index ["updated_by_id"], name: "index_marketplace_banners_on_updated_by_id"
    t.check_constraint "\"position\" >= 0", name: "banner_position_nonnegative"
    t.check_constraint "ends_at IS NULL OR starts_at IS NULL OR ends_at > starts_at", name: "banner_valid_schedule"
  end

  create_table "marketplace_contents", force: :cascade do |t|
    t.string "key", null: false
    t.string "title", default: "", null: false
    t.text "body"
    t.string "button_label"
    t.string "button_url"
    t.boolean "active", default: false, null: false
    t.integer "position", default: 0, null: false
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_marketplace_contents_on_key", unique: true
    t.index ["updated_by_id"], name: "index_marketplace_contents_on_updated_by_id"
    t.check_constraint "\"position\" >= 0", name: "marketplace_content_position_valid"
  end

  create_table "media_assets", force: :cascade do |t|
    t.string "name", null: false
    t.string "alt_text", default: "", null: false
    t.string "checksum", null: false
    t.bigint "uploaded_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["checksum"], name: "index_media_assets_on_checksum", unique: true
    t.index ["uploaded_by_id"], name: "index_media_assets_on_uploaded_by_id"
  end

  create_table "order_events", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.bigint "user_id", null: false
    t.string "from_status", null: false
    t.string "to_status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id", "created_at"], name: "index_order_events_on_order_id_and_created_at"
    t.index ["order_id"], name: "index_order_events_on_order_id"
    t.index ["user_id"], name: "index_order_events_on_user_id"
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
    t.text "description"
    t.string "address"
    t.string "opening_hours"
    t.string "contact"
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
  add_foreign_key "categories", "categories", column: "parent_id"
  add_foreign_key "checkouts", "users"
  add_foreign_key "content_pages", "media_assets", column: "share_media_asset_id"
  add_foreign_key "content_pages", "users", column: "updated_by_id"
  add_foreign_key "home_sections", "media_assets"
  add_foreign_key "home_sections", "users", column: "updated_by_id"
  add_foreign_key "inventory_movements", "orders"
  add_foreign_key "inventory_movements", "product_variants"
  add_foreign_key "inventory_movements", "product_variants", column: ["product_variant_id", "store_id"], primary_key: ["id", "store_id"], name: "fk_inventory_variant_store"
  add_foreign_key "inventory_movements", "stores"
  add_foreign_key "inventory_movements", "users"
  add_foreign_key "marketplace_banners", "categories"
  add_foreign_key "marketplace_banners", "stores"
  add_foreign_key "marketplace_banners", "users", column: "updated_by_id"
  add_foreign_key "marketplace_contents", "users", column: "updated_by_id"
  add_foreign_key "media_assets", "users", column: "uploaded_by_id"
  add_foreign_key "order_events", "orders"
  add_foreign_key "order_events", "users"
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
