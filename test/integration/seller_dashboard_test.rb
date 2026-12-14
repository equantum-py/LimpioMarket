require "test_helper"
class SellerDashboardTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  test "dashboard isolates approved stores" do
    seller = User.create!(email: "dashboard-seller@example.test", password: "password123", role: :seller)
    own = Store.create!(name: "Own store", status: :approved)
    foreign = Store.create!(name: "Foreign store", status: :approved)
    suspended = Store.create!(name: "Suspended store", status: :suspended)
    [own, suspended].each { |store| StoreMembership.create!(user: seller, store: store) }
    category = Category.create!(name: "Dashboard category")
    [own, foreign, suspended].each { |store| store.products.create!(name: store.name + " product", category: category) }
    get seller_root_path
    assert_redirected_to new_user_session_path
    sign_in seller
    get seller_root_path
    assert_response :success
    assert_select "h3", text: "Own store product"
    assert_select "h3", text: "Foreign store product", count: 0
    assert_select "h3", text: "Suspended store product", count: 0
  end
  test "customer cannot access dashboard" do
    sign_in User.create!(email: "dashboard-buyer@example.test", password: "password123")
    get seller_root_path
    assert_response :forbidden
  end
end
