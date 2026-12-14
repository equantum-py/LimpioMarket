require "test_helper"
class SellerPaginationTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "seller catalog paginates only its own approved products" do
    seller = User.create!(email: "seller-pages@example.test", password: "password123", role: :seller)
    store = Store.create!(name: "Seller page own", status: :approved)
    other = Store.create!(name: "Seller page foreign", status: :approved)
    StoreMembership.create!(user: seller, store: store)
    category = Category.create!(name: "Seller page category")
    28.times { |i| store.products.create!(name: "Own page #{i}", category: category) }
    other.products.create!(name: "Foreign page item", category: category)
    sign_in seller
    get seller_products_path
    assert_response :success
    assert_select ".workspace-table-shell tbody tr", count: 25
    assert_select "nav.workspace-pagination a", text: "Siguiente"
    assert_not_includes response.body, "Foreign page item"
    get seller_products_path(page: 2)
    assert_response :success
    assert_select ".workspace-table-shell tbody tr", count: 3
    assert_select "nav.workspace-pagination a", text: "Anterior"
    assert_not_includes response.body, "Foreign page item"
  end
end
