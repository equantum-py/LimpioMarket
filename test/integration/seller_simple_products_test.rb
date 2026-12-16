require "test_helper"

class SellerSimpleProductsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @seller = User.create!(email: "simple-seller@example.test", password: "password123", role: :seller)
    @other = User.create!(email: "simple-other@example.test", password: "password123", role: :seller)
    @store = Store.create!(name: "Simple own", status: :approved)
    @foreign_store = Store.create!(name: "Simple foreign", status: :approved)
    StoreMembership.create!(user: @seller, store: @store)
    StoreMembership.create!(user: @other, store: @foreign_store)
    @category = Category.create!(name: "Simple catalog")
    sign_in @seller
  end

  test "one step create with price and stock" do
    post seller_products_path, params: {store_id: @store.id, product: {name: "Simple", category_id: @category.id, active: "1"}, simple_variant: {price_pyg: 25000, stock: 7}}
    assert_response :see_other
    product = @store.products.find_by!(name: "Simple")
    assert product.active?
    assert_equal 25000, product.product_variants.first.price_pyg
    assert_equal 7, product.product_variants.first.stock
  end

  test "one step invalid stock rolls back entire product" do
    assert_no_difference "Product.count" do
      post seller_products_path, params: {store_id: @store.id, product: {name: "Bad", category_id: @category.id, active: "1"}, simple_variant: {price_pyg: 10000, stock: -3}}
    end
    assert_response :unprocessable_entity
  end

  test "quick stock edit uses inventory service and foreign product is blocked" do
    product = @store.products.create!(name: "Own", category: @category)
    variant = product.product_variants.create!(sku: "SIMPLE", price_pyg: 5000, stock: 4)
    patch quick_update_seller_product_path(product), params: {price_pyg: 6000, stock: 9}
    assert_response :see_other
    assert_equal 6000, variant.reload.price_pyg
    assert_equal 9, variant.stock
    assert_equal 1, InventoryMovement.where(product_variant: variant).count
    foreign = @foreign_store.products.create!(name: "Foreign", category: @category)
    patch quick_update_seller_product_path(foreign), params: {price_pyg: 1, stock: 0}
    assert_response :not_found
  end
end
