require "test_helper"

class SellerStoreProfileTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @seller = User.create!(email: "profile-seller@example.test", password: "password123", role: :seller)
    @other = User.create!(email: "profile-other@example.test", password: "password123", role: :seller)
    @store = Store.create!(name: "Profile own", status: :approved)
    @foreign = Store.create!(name: "Profile foreign", status: :approved)
    StoreMembership.create!(user: @seller, store: @store)
    StoreMembership.create!(user: @other, store: @foreign)
    sign_in @seller
  end

  test "seller updates own profile but cannot modify status commission or foreign store" do
    patch seller_store_path(@store), params: {store: {name: "Updated", contact: "0981000000", status: "suspended", commission_bps: 9900}}
    assert_response :see_other
    assert_equal "Updated", @store.reload.name
    assert_equal "approved", @store.status
    assert_equal 0, @store.commission_bps
    patch seller_store_path(@foreign), params: {store: {name: "Hacked"}}
    assert_response :not_found
    assert_equal "Profile foreign", @foreign.reload.name
  end

  test "non seller cannot view or edit stores" do
    sign_in User.create!(email: "profile-buyer@example.test", password: "password123")
    get seller_stores_path
    assert_response :forbidden
  end
end
