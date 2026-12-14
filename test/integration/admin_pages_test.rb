require "test_helper"
class AdminPagesTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "pages-admin@example.test", password: "password123", role: :super_admin)
    @seller = User.create!(email: "pages-seller@example.test", password: "password123", role: :seller)
  end

  test "drafts remain inaccessible and published pages appear publicly and in sitemap" do
    sign_in @admin
    post admin_pages_path, params: {content_page: {title: "Cómo comprar", slug: "como-comprar",
      body: "<p>Comprá cerca.</p><script>alert(1)</script>", seo_title: "Comprar en Limpio", published: false}}
    assert_response :see_other
    page = ContentPage.find_by!(slug: "como-comprar")
    get public_page_path(slug: page.slug)
    assert_response :not_found
    get "/sitemap.xml"
    assert_response :success
    assert_not_includes response.body, "como-comprar"
    patch admin_page_path(page), params: {content_page: {published: true}}
    assert_response :see_other
    get public_page_path(slug: page.slug)
    assert_response :success
    assert_select "h1", "Cómo comprar"
    assert_select "script", text: "alert(1)", count: 0
    assert_select 'meta[property="og:title"][content="Comprar en Limpio"]'
    get "/sitemap.xml"
    assert_response :success
    assert_includes response.body, "como-comprar"
  end

  test "unsafe page identifier is rejected and vendor cannot manage pages" do
    sign_in @admin
    post admin_pages_path, params: {content_page: {title: "Peligro", slug: "../admin", published: true}}
    assert_response :unprocessable_entity
    sign_out @admin
    sign_in @seller
    get admin_pages_path
    assert_response :forbidden
    post admin_pages_path, params: {content_page: {title: "Prohibido", slug: "prohibido", published: true}}
    assert_response :forbidden
  end

  test "social image is persisted, shared publicly and protected from deletion" do
    require "digest"
    sign_in @admin
    asset = MediaAsset.new(name: "Portada comercial", checksum: Digest::SHA256.hexdigest("portada"), uploaded_by: @admin)
    asset.file.attach(Rack::Test::UploadedFile.new(StringIO.new("imagen"), "image/png", original_filename: "portada.png"))
    assert asset.save, asset.errors.full_messages.join(", ")
    post admin_pages_path, params: {content_page: {title: "Nuestra ciudad", slug: "nuestra-ciudad",
      published: true, share_media_asset_id: asset.id}}
    assert_response :see_other
    page = ContentPage.find_by!(slug: "nuestra-ciudad")
    assert_equal asset.id, page.share_media_asset_id
    get public_page_path(slug: page.slug)
    assert_response :success
    assert_select 'meta[property="og:image"]'
    assert_select "img.lm-page-cover"
    assert_not asset.destroy
    assert MediaAsset.exists?(asset.id)
    page.update!(share_media_asset: nil)
    assert asset.destroy
  end
end
