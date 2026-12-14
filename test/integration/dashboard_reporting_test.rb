require "test_helper"

class DashboardReportingTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "report-admin@example.test", password: "password123", role: :super_admin)
    @seller = User.create!(email: "report-seller@example.test", password: "password123", role: :seller)
    @buyer = User.create!(email: "report-buyer@example.test", password: "password123")
    @own = Store.create!(name: "Report own", status: :approved, commission_bps: 500)
    @foreign = Store.create!(name: "Report foreign", status: :approved, commission_bps: 1000)
    StoreMembership.create!(store: @own, user: @seller)
    category = Category.create!(name: "Dashboard report")
    @own_variant = @own.products.create!(name: "Report product own", category: category, active: true)
      .product_variants.create!(sku: "REPORT-OWN", price_pyg: 10000, stock: 15)
    @foreign_variant = @foreign.products.create!(name: "Report product foreign", category: category, active: true)
      .product_variants.create!(sku: "REPORT-FOREIGN", price_pyg: 60000, stock: 15)
    @checkout = CheckoutCreator.call(user: @buyer, items: [
      {variant_id: @own_variant.id, quantity: 2},
      {variant_id: @foreign_variant.id, quantity: 1}
    ])
  end

  test "superadmin dashboard reports real totals, stores and products" do
    sign_in @admin
    get admin_root_path(days: 30)
    assert_response :success
    assert_select "h1", "Panel de control"
    assert_includes response.body, "Gs. 80.000"
    assert_includes response.body, "Gs. 7.000"
    assert_includes response.body, "Report own"
    assert_includes response.body, "Report product own"
    assert_select ".workspace-bars .workspace-bar", minimum: 1
    assert_select ".workspace-orders-chart .workspace-bar", minimum: 1
  end

  test "seller dashboard excludes foreign commerce even under forged filter" do
    sign_in @seller
    get seller_root_path
    assert_response :success
    assert_includes response.body, "Gs. 20.000"
    assert_includes response.body, "Gs. 19.000"
    assert_not_includes response.body, "Report foreign"
    get seller_root_path(store_id: @foreign.id)
    assert_response :success
    assert_not_includes response.body, "Report foreign"
    assert_includes response.body, "Gs. 0"
  end

  test "cancelled orders do not inflate sales" do
    order = @checkout.orders.find_by!(store: @own)
    OrderTransition.call(order: order, user: @admin, to_status: "cancelled")
    sign_in @admin
    get admin_root_path
    assert_response :success
    assert_includes response.body, "Gs. 60.000"
    assert_includes response.body, "Gs. 6.000"
  end
end
