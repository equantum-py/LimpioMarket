require "test_helper"

class AdminAccessTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "anonymous user cannot access admin" do
    get admin_root_path
    assert_redirected_to new_user_session_path
  end

  test "customer cannot access admin" do
    user = User.create!(
      email: "customer-admin-test@example.test",
      password: "test-only-password"
    )
    sign_in user
    get admin_root_path
    assert_response :forbidden
  end

  test "seller cannot access admin" do
    user = User.create!(
      email: "seller-admin-test@example.test",
      password: "test-only-password",
      role: :seller
    )
    sign_in user
    get admin_root_path
    assert_response :forbidden
  end

  test "super administrator can access admin" do
    user = User.create!(
      email: "super-admin-test@example.test",
      password: "test-only-password",
      role: :super_admin
    )
    sign_in user
    get admin_root_path
    assert_response :success
    assert_select "h1", "Panel de control"
  end
end
