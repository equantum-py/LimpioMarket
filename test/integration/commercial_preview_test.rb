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
    assert_select ".lm-category-section .lm-category-rail .tile", 10
    assert_select ".lm-category-section .lm-category-rail a[href]", 10
    assert_select ".goods article", minimum: 32
    assert_select "form[action='/carrito']", count: 0
    assert_select "#comercios + section .tiles .tile", count: 12
    assert_select ".goods a[href*=\'/productos/demo-\']"
    headings = css_select("h2").map(&:text)
    ["Encontrá lo mejor de la semana", "Todo para tu día a día", "Tecnología y hogar", "Moda y belleza"].each { |title| assert_includes headings, title }
    assert_select ".lm-commercial-home .goods", 4
    preview_headings = css_select(".lm-commercial-home h2").map(&:text)
    preview_cards = css_select(".lm-commercial-home .goods article h3 a").map { |link| link["href"] }
    assert_equal preview_cards.uniq, preview_cards
    assert_select ".lm-commercial-home .goods", 4
    assert_select ".lm-footer-grid > div", 4
    get root_path
    assert_response :success
    assert_equal preview_headings, css_select(".lm-commercial-home h2").map(&:text)
    assert_equal preview_cards, css_select(".lm-commercial-home .goods article h3 a").map { |link| link["href"] }
    assert_select ".goods a[href*=\'/productos/demo-\']", minimum: 1
    assert_select ".lm-home-benefits", 1
  end
end
