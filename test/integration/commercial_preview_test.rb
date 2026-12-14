require "test_helper"

class CommercialPreviewTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  test "catalog has sixty isolated products and twelve merchants" do
    assert_equal 60, PreviewCatalog.products.length
    assert_equal 12, PreviewCatalog.stores.length
    assert_equal 12, PreviewCatalog::CATEGORIES.length
    assert PreviewCatalog.products.all? { |item| item[:price].positive? && item[:name].present? }
  end

  test "private commercial preview requires authentication" do
    get commercial_preview_path
    assert_redirected_to new_user_session_path
  end

  test "ordinary customers cannot access private commercial preview" do
    customer = User.create!(email: "preview-customer@example.test", password: "ExamplePassword123!")
    sign_in customer
    get commercial_preview_path
    assert_response :forbidden
  end

  test "admin preview has no purchase forms and is not indexable" do
    admin = User.create!(email: "preview-admin@example.test", password: "ExamplePassword123!", role: :super_admin)
    sign_in admin
    get commercial_preview_path
    assert_response :success
    assert_equal "noindex, nofollow, noarchive", response.headers["X-Robots-Tag"]
    assert_match(/no-store/, response.headers["Cache-Control"])
    assert_select ".lm-preview-product", count: 12 + 10 + 12 + 60 + 12
    assert_select "form[action='/carrito']", count: 0
    assert_select ".lm-preview-store", count: 12
    assert_select ".lm-preview-product-cta[aria-disabled='true']"
  end
end
