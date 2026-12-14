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
    assert_response :unprocessable_entity
    assert_not MarketplaceBanner.exists?(title: "Campaña paraguaya")
    post admin_banners_path, params: {marketplace_banner: {title: "Campaña paraguaya", placement: "home_carousel", published: "0", button_label: "Ver", button_url: "/#productos"}}
    assert_response :see_other
    banner = MarketplaceBanner.find_by!(title: "Campaña paraguaya")
    assert_equal @admin.id, banner.updated_by_id
    get admin_banner_path(banner)
    assert_response :success
    assert_select "h2", "Campaña paraguaya"
    get root_path
    assert_select ".lm-commercial-banner h3", text: "Campaña paraguaya", count: 0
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
    banner = MarketplaceBanner.create!(title: "Campaña futura", published: false, placement: "home_carousel",
      starts_at: 3.days.from_now, updated_by: @admin)
    assert_equal "Borrador", banner.lifecycle
    get root_path
    assert_select ".lm-commercial-banner h3", text: "Campaña futura", count: 0
    banner.update!(starts_at: 2.days.ago, ends_at: 1.day.ago)
    assert_equal "Borrador", banner.lifecycle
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


  test "visual editor exposes independent responsive image upload zones" do
    sign_in @admin
    get new_admin_banner_path
    assert_response :success
    assert_select '[data-banner-editor]', 1
    assert_select '[data-banner-file="desktop"]', 1
    assert_select '[data-banner-file="mobile"]', 1
    assert_select 'details.lm-banner-advanced', 1
    assert_select 'input[name="marketplace_banner[title]"]', 1
    assert_select 'input[name="marketplace_banner[button_url]"]', 1
    assert_select 'form[enctype="multipart/form-data"][data-turbo="false"]', 1
  end

  test "real uploaded desktop and mobile images survive reload and render as responsive clickable campaign" do
    sign_in @admin
    upload = lambda do |name|
      data = Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO8foqkAAAAASUVORK5CYII=")
      Rack::Test::UploadedFile.new(StringIO.new(data), "image/png", original_filename: name)
    end
    post admin_banners_path, params: {marketplace_banner: {
      title: "Campaña visual", placement: "home_carousel", published: "1",
      button_url: "/#productos", desktop_image: upload.call("desktop.png"),
      mobile_image: upload.call("mobile.png")
    }}
    assert_response :see_other
    banner = MarketplaceBanner.find_by!(title: "Campaña visual")
    assert banner.reload.desktop_image.attached?
    assert banner.reload.mobile_image.attached?
    assert banner.desktop_image.blob.service.exist?(banner.desktop_image.blob.key)
    assert banner.mobile_image.blob.service.exist?(banner.mobile_image.blob.key)
    assert_equal "image/png", banner.desktop_image.blob.content_type
    assert banner.desktop_image.blob.service.download(banner.desktop_image.blob.key).bytesize.positive?
    get admin_banners_path
    assert_response :success
    assert_select ".lm-banner-campaign img[alt='Vista Desktop de Campaña visual']", 1
    assert_select ".lm-banner-campaign img[alt='Vista Mobile de Campaña visual']", 1
    get root_path
    assert_response :success
    assert_select ".lm-commercial-banner.lm-banner-with-image picture", minimum: 1
    assert_select "source[media='(max-width: 768px)']", minimum: 1
    assert_select "a.lm-banner-image-link[href='/#productos']", minimum: 1
    assert_select ".lm-commercial-banner.lm-banner-with-image .lm-commercial-banner-copy", count: 0
    patch admin_banner_path(banner), params: {marketplace_banner: {published: "1"}, remove_desktop_image: "1"}
    assert_response :unprocessable_entity
    assert banner.reload.desktop_image.attached?

    patch admin_banner_path(banner), params: {marketplace_banner: {
      desktop_image: upload.call("desktop-nuevo.png"),
      mobile_image: upload.call("mobile-nuevo.png")
    }}
    assert_response :see_other
    banner.reload
    assert_equal "desktop-nuevo.png", banner.desktop_image.filename.to_s
    assert_equal "mobile-nuevo.png", banner.mobile_image.filename.to_s
    assert banner.desktop_image.blob.service.exist?(banner.desktop_image.blob.key)
    get root_path
    assert_select ".lm-banner-with-image picture", minimum: 1
    patch admin_banner_path(banner), params: {marketplace_banner: {published: "0"}, remove_mobile_image: "1"}
    assert_response :see_other
    assert_not banner.reload.mobile_image.attached?
    assert banner.desktop_image.attached?
    patch admin_banner_path(banner), params: {marketplace_banner: {published: "1"}}
    assert_response :see_other
    assert banner.reload.published?
    get root_path
    assert_select ".lm-banner-with-image picture", minimum: 1
  end

  test "admins can select and replace existing images from the visual library" do
    sign_in @admin
    file_data = Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO8foqkAAAAASUVORK5CYII=")
    assets = %w[foto-uno.png foto-dos.png].map do |name|
      asset = MediaAsset.new(name: name, checksum: Digest::SHA256.hexdigest(name), uploaded_by: @admin)
      asset.file.attach(io: StringIO.new(file_data), filename: name, content_type: "image/png")
      asset.save!
      asset
    end

    get new_admin_banner_path
    assert_response :success
    assert_select '[data-banner-library-open="desktop"]', 1
    assert_select '[data-banner-library-dialog="mobile"]', 1
    assert_select 'option[data-preview]', minimum: 2

    post admin_banners_path, params: {
      marketplace_banner: { title: "Banner de biblioteca", placement: "home_carousel", published: "1", button_url: "/#productos" },
      desktop_asset_id: assets.first.id,
      mobile_asset_id: assets.last.id
    }
    assert_response :see_other
    banner = MarketplaceBanner.find_by!(title: "Banner de biblioteca")
    assert_equal assets.first.file.blob_id, banner.reload.desktop_image.blob_id
    assert_equal assets.last.file.blob_id, banner.mobile_image.blob_id

    patch admin_banner_path(banner), params: {
      marketplace_banner: { title: "Banner de biblioteca", placement: "home_carousel", published: "1" },
      desktop_asset_id: assets.last.id
    }
    assert_response :see_other
    assert_equal assets.last.file.blob_id, banner.reload.desktop_image.blob_id
    assert_equal assets.last.file.blob_id, banner.mobile_image.blob_id
    assert assets.first.reload.file.attached?
  end


  test "published main carousel is always immediately below navigation regardless of CMS carousel section" do
    HomeSection.create!(kind: "carousel", title: "Sección anterior", position: 0, published: true, item_limit: 8, updated_by: @admin)
    banner = MarketplaceBanner.create!(title: "banner principal", placement: "home_carousel", position: 0, published: false, updated_by: @admin)
    get root_path
    assert_response :success
    assert_select ".lm-responsive-campaigns .lm-commercial-banner", 0
    assert_select ".lm-responsive-campaigns .lm-commercial-banner h3", text: "banner principal", count: 0
    assert_select ".lm-dynamic-section .lm-responsive-campaigns", 0
    assert_not MarketplaceBanner.visible.where(placement: "home_carousel").exists?(id: banner.id)
  end

  test "legacy image-less published campaign remains editable but never appears in the public carousel" do
    sign_in @admin
    campaign = MarketplaceBanner.create!(title: "Banner 14/12/2026 17:05", placement: "home_carousel", published: false)
    campaign.update_columns(published: true)
    assert_equal "Sin imagen", campaign.reload.lifecycle
    get admin_banners_path
    assert_response :success
    assert_select ".lm-banner-campaign-info h2", text: campaign.title
    assert_select ".lm-banner-campaign-status", text: /Sin imagen/
    get root_path
    assert_response :success
    assert_select ".lm-responsive-campaigns .lm-commercial-banner h3", text: campaign.title, count: 0
    patch admin_banner_path(campaign), params: { marketplace_banner: { published: "1" } }
    assert_response :unprocessable_entity
  end

  test "quick publish generates title, position and immediate published status" do
    sign_in @admin
    get new_admin_banner_path
    assert_response :success
    assert_select 'input[type="submit"][value="Publicar banner"]', 1
    assert_select 'input[type="submit"]', 1
    assert_select 'details.lm-banner-advanced:not([open])', 1
    assert_select 'input[name="marketplace_banner[title]"]', 1
    post admin_banners_path, params: { marketplace_banner: { placement: "home_carousel", published: "1" } }
    assert_response :unprocessable_entity
    assert_equal 0, MarketplaceBanner.count
    post admin_banners_path, params: { marketplace_banner: { placement: "home_carousel" } }
    assert_response :unprocessable_entity
    assert_equal 0, MarketplaceBanner.count
  end

  test "banner upload rejects malformed images and external links" do
    sign_in @admin
    bad = Rack::Test::UploadedFile.new(StringIO.new("not a real PNG"), "image/png", original_filename: "bad.png")
    post admin_banners_path, params: {marketplace_banner: {title: "Mal", placement: "home_carousel", desktop_image: bad}}
    assert_response :unprocessable_entity
    assert_not MarketplaceBanner.exists?(title: "Mal")
    post admin_banners_path, params: {marketplace_banner: {title: "Mal URL", button_url: "//external.example"}}
    assert_response :unprocessable_entity
  end
end
