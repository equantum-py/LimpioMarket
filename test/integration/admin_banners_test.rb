require "test_helper"
class AdminBannersTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  setup do
    @admin = User.create!(email: "banner-admin@example.test", password: "password123", role: :super_admin)
    @seller = User.create!(email: "banner-seller@example.test", password: "password123", role: :seller)
  end

  test "admin can create schedule preview duplicate and archive banners" do
    sign_in @admin
    post admin_banners_path, params: {marketplace_banner: {title: "Campaña paraguaya",
      placement: "home_carousel", published: true, button_label: "Ver", button_url: "/#productos"}}
    assert_response :see_other
    banner = MarketplaceBanner.find_by!(title: "Campaña paraguaya")
    assert_equal @admin.id, banner.updated_by_id
    get admin_banner_path(banner)
    assert_response :success
    assert_select "h2", "Campaña paraguaya"
    get root_path
    assert_select ".lm-commercial-banner", minimum: 1
    assert_select ".lm-commercial-banner h3", "Campaña paraguaya"
    post duplicate_admin_banner_path(banner)
    assert_response :see_other
    assert_equal 2, MarketplaceBanner.count
    assert_equal "Borrador", MarketplaceBanner.order(:id).last.lifecycle
    patch admin_banner_path(banner), params: {marketplace_banner: {published: false}}
    assert_response :see_other
    get root_path
    assert_select ".lm-commercial-banner h3", text: "Campaña paraguaya", count: 0
  end

  test "programmed banners are hidden until start and after expiry" do
    sign_in @admin
    banner = MarketplaceBanner.create!(title: "Campaña futura", published: true, placement: "home_carousel",
      starts_at: 3.days.from_now, updated_by: @admin)
    assert_equal "Programado", banner.lifecycle
    get root_path
    assert_select ".lm-commercial-banner h3", text: "Campaña futura", count: 0
    banner.update!(starts_at: 2.days.ago, ends_at: 1.day.ago)
    assert_equal "Vencido", banner.lifecycle
    get root_path
    assert_select ".lm-commercial-banner h3", text: "Campaña futura", count: 0
  end

  test "buyers and vendors cannot access or mutate CMS" do
    sign_in @seller
    get admin_banners_path
    assert_response :forbidden
    post admin_banners_path, params: {marketplace_banner: {title: "Prohibido"}}
    assert_response :forbidden
    sign_out @seller
    get admin_banners_path
    assert_redirected_to new_user_session_path
  end

  test "rejects malicious external URLs and missing category context" do
    sign_in @admin
    post admin_banners_path, params: {marketplace_banner: {title: "Sitio", placement: "home_carousel", button_url: "javascript:alert(1)"}}
    assert_response :unprocessable_entity
    post admin_banners_path, params: {marketplace_banner: {title: "Categoría", placement: "category"}}
    assert_response :unprocessable_entity
    assert_equal 0, MarketplaceBanner.count
  end
end
