require "test_helper"

class AdminCmsReorderingTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "reorder-admin@example.test", password: "password123", role: :super_admin)
    @seller = User.create!(email: "reorder-seller@example.test", password: "password123", role: :seller)
  end

  test "reorder banners only within their placement" do
    sign_in @admin
    first = MarketplaceBanner.create!(title: "Primero", placement: "home_carousel", position: 0)
    second = MarketplaceBanner.create!(title: "Segundo", placement: "home_carousel", position: 1)
    campaign = MarketplaceBanner.create!(title: "Campaña", placement: "campaign", position: 0)
    patch reorder_admin_banners_path, params: {group: "home_carousel", ids: [second.id.to_s, first.id.to_s]}
    assert_response :no_content
    assert_equal [second.id, first.id], MarketplaceBanner.where(placement: "home_carousel").order(:position, :id).pluck(:id)
    assert_equal 0, campaign.reload.position
    assert_equal @admin.id, second.reload.updated_by_id
    patch reorder_admin_banners_path, params: {group: "home_carousel", ids: [campaign.id.to_s, first.id.to_s]}
    assert_response :unprocessable_entity
  end

  test "reorder homepage sections and reject forged ids" do
    sign_in @admin
    a = HomeSection.create!(kind: "benefits", title: "A", position: 0)
    b = HomeSection.create!(kind: "benefits", title: "B", position: 1)
    patch reorder_admin_home_sections_path, params: {ids: [b.id.to_s, a.id.to_s]}
    assert_response :no_content
    assert_equal [b.id, a.id], HomeSection.order(:position, :id).pluck(:id)
    patch reorder_admin_home_sections_path, params: {ids: [a.id.to_s]}
    assert_response :unprocessable_entity
  end

  test "reordering prohibited for seller" do
    sign_in @seller
    patch reorder_admin_banners_path, params: {group: "home_carousel", ids: []}
    assert_response :forbidden
    patch reorder_admin_home_sections_path, params: {ids: []}
    assert_response :forbidden
  end
end
