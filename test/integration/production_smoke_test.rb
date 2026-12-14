require "test_helper"

# P0 regression: production-like empty CMS and standard application routes must never
# unexpectedly raise, return HTTP 500, or require uploaded files to be available.
class ProductionSmokeTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "p0-admin@example.test", password: "password123", role: :super_admin)
    @seller = User.create!(email: "p0-seller@example.test", password: "password123", role: :seller)
  end

  test "public home, sign in, search, sitemap and readiness respond" do
    get root_path
    assert_response :success
    get root_path(q: "sin producto")
    assert_response :success
    get root_path(category: "987654")
    assert_response :success
    get new_user_session_path
    assert_response :success
    get "/sitemap.xml"
    assert_response :success
    get "/healthz"
    assert_response :success
    assert_equal "ok", response.parsed_body.fetch("status")
  end

  test "admin panel, catalog, CMS, orders and multimedia load" do
    sign_in @admin
    paths = [
      admin_root_path, admin_products_path, admin_categories_path, admin_inventory_index_path,
      seller_orders_path, admin_contents_path, admin_banners_path,
      admin_media_assets_path, admin_pages_path, admin_home_sections_path
    ]
    paths.each do |path|
      get path
      assert_response :success, "Smoke request failed on #{path}: #{response.status}"
    end
  end

  test "seller dashboard, products, inventory and orders load" do
    sign_in @seller
    [seller_root_path, seller_products_path, seller_inventory_index_path, seller_orders_path].each do |path|
      get path
      assert_response :success, "Smoke request failed on #{path}: #{response.status}"
    end
  end

  test "marketplace survives CMS migration lag with explicit admin service unavailable" do
    original = CmsSchema.method(:available?)
    with_schema_override(->(table) { table == :marketplace_banners ? false : original.call(table) }) do
      get root_path
      assert_response :success
      assert_select ".hero h1", minimum: 1
      get "/healthz"
      assert_response :success
      assert_equal "degraded", response.parsed_body.fetch("status")
      sign_in @admin
      get admin_banners_path
      assert_response :service_unavailable
      assert_match(/migraciones/, response.body)
    end
  end

  test "legacy catalog still renders when all new CMS tables are unavailable" do
    with_schema_override(->(_table) { false }) do
      get root_path
      assert_response :success
      assert_select "h1", minimum: 1
      get "/sitemap.xml"
      assert_response :success
      get public_page_path(slug: "no-publicada")
      assert_response :not_found
    end
  end
  test "home renders without Active Storage tables or remote uploads" do
    original = StorageReadiness.method(:available?)
    StorageReadiness.define_singleton_method(:available?) { false }
    get root_path
    assert_response :success
    assert_select ".hero", minimum: 1
    assert_select ".product-grid", minimum: 0, maximum: 1
  ensure
    StorageReadiness.define_singleton_method(:available?, original) if original
  end

  private

  def with_schema_override(callable)
    original = CmsSchema.method(:available?)
    CmsSchema.define_singleton_method(:available?, &callable)
    yield
  ensure
    CmsSchema.define_singleton_method(:available?, original) if original
  end
end
