require "test_helper"

class AdminManagementTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "administrator-management@example.test", password: "test-only-password", role: :super_admin)
    @customer = User.create!(email: "customer-management@example.test", password: "test-only-password")
  end

  test "anonymous and customer cannot manage stores" do
    get admin_stores_path
    assert_redirected_to new_user_session_path
    sign_in @customer
    get admin_stores_path
    assert_response :forbidden
    post admin_stores_path, params: {store: {name: "Unauthorized", status: "approved"}}
    assert_response :forbidden
    assert_nil Store.find_by(name: "Unauthorized")
  end

  test "administrator creates and updates store and views team" do
    sign_in @admin
    get admin_stores_path
    assert_response :success
    assert_difference "Store.count", 1 do
      post admin_stores_path, params: {store: {name: "Comercio Limpio", status: "pending", commission_bps: 350}}
    end
    store = Store.find_by!(name: "Comercio Limpio")
    assert_redirected_to admin_store_path(store)
    patch admin_store_path(store), params: {store: {status: "approved", commission_bps: 500}}
    assert_redirected_to admin_store_path(store)
    assert store.reload.approved?
    assert_equal 500, store.commission_bps
    get admin_store_path(store)
    assert_response :success
  end

  test "admin cannot change own role, but may update customer" do
    sign_in @admin
    patch admin_user_path(@admin), params: {user: {role: "customer"}}
    assert_response :unprocessable_entity
    assert @admin.reload.super_admin?
    patch admin_user_path(@customer), params: {user: {role: "seller"}}
    assert_redirected_to edit_admin_user_path(@customer)
    assert @customer.reload.seller?
  end

  test "user cannot promote themselves" do
    sign_in @customer
    patch admin_user_path(@customer), params: {user: {role: "super_admin"}}
    assert_response :forbidden
    assert @customer.reload.customer?
  end
end
