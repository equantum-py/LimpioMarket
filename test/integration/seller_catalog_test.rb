require "test_helper"
class SellerCatalogTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  setup do
    @seller = User.create!(email: "catalog@example.test", password: "password123", role: :seller)
    @store = Store.create!(name: "Catalog own", status: :approved)
    @other = Store.create!(name: "Catalog other", status: :approved)
    StoreMembership.create!(user: @seller, store: @store)
    @category = Category.create!(name: "Catalog")
    sign_in @seller
  end
  test "product and variant lifecycle" do
    post seller_products_path, params: {store_id: @store.id, product: {name: "New", category_id: @category.id, active: true}}
    assert_response :see_other
    product = @store.products.find_by!(name: "New")
    get edit_seller_product_path(product)
    assert_response :success
    post seller_product_variants_path(product), params: {product_variant: {sku: "NEW", price_pyg: 5000, stock: 3}}
    assert_response :see_other
    variant = product.product_variants.first
    patch seller_product_variant_path(product, variant), params: {product_variant: {price_pyg: -1}}
    assert_response :unprocessable_entity
    assert_equal 5000, variant.reload.price_pyg
    patch seller_product_path(product), params: {product: {active: false}}
    assert_response :see_other
    refute product.reload.active?
    delete seller_product_path(product)
    assert_response :see_other
    refute Product.exists?(product.id)
  end
  test "foreign product cannot be modified or deleted" do
    product = @other.products.create!(name: "Foreign", category: @category)
    patch seller_product_path(product), params: {product: {name: "Changed"}}
    assert_response :not_found
    sign_in @seller
    delete seller_product_path(product)
    assert_response :not_found
    sign_in @seller
    post seller_product_variants_path(product), params: {product_variant: {sku: "X", price_pyg: 1, stock: 1}}
    assert_response :not_found
    assert_equal "Foreign", product.reload.name
  end
end
