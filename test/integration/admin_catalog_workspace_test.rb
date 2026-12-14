require "test_helper"
class AdminCatalogWorkspaceTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "catalog-admin@example.test", password: "password123", role: :super_admin)
    @seller = User.create!(email: "catalog-seller@example.test", password: "password123", role: :seller)
    @buyer = User.create!(email: "catalog-buyer@example.test", password: "password123")
    @store = Store.create!(name: "Tienda catálogo", status: :approved)
    category = Category.create!(name: "Colección catálogo")
    @product = @store.products.create!(name: "Artículo de prueba", active: true, category: category)
    @variant = @product.product_variants.create!(sku: "CAT-ADMIN-1", stock: 3, price_pyg: 30000)
  end

  test "admin reads global products and inventory while sellers remain restricted" do
    sign_in @admin
    get admin_products_path
    assert_response :success
    assert_select "td", text: /Artículo de prueba/
    get admin_inventory_index_path(filter: "low")
    assert_response :success
    assert_select "td", text: /CAT-ADMIN-1/
    sign_out @admin
    sign_in @seller
    get admin_products_path
    assert_response :forbidden
    get admin_inventory_index_path
    assert_response :forbidden
  end

  test "customer filter is functional and pagination is available" do
    sign_in @admin
    get admin_users_path(role: "customer")
    assert_response :success
    assert_select "td", text: /catalog-buyer@example.test/
    assert_select "td", text: /catalog-admin@example.test/, count: 0
    27.times { |i| Store.create!(name: "Pagination store #{i}") }
    get admin_stores_path
    assert_response :success
    assert_select "nav.workspace-pagination a", text: "Siguiente"
    get admin_stores_path(page: 2)
    assert_response :success
    assert_select "nav.workspace-pagination a", text: "Anterior"
  end

  test "authentication screens remain functional" do
    get new_user_session_path
    assert_response :success
    assert_select "input[type=email]"
    assert_select ".lm-auth-story"
    get new_user_registration_path
    assert_response :success
    assert_select "input[type=password]", minimum: 2
  end
end
