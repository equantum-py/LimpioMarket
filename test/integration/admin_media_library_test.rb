require "test_helper"
require "digest"
class AdminMediaLibraryTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "media-admin@example.test", password: "password123", role: :super_admin)
    @seller = User.create!(email: "media-seller@example.test", password: "password123", role: :seller)
  end

  test "media library remains forbidden for sellers and buyers" do
    sign_in @seller
    get admin_media_assets_path
    assert_response :forbidden
    post admin_media_assets_path
    assert_response :forbidden
  end

  test "image metadata and deletion protection for reused attachments" do
    sign_in @admin
    get admin_media_assets_path
    assert_response :success
    asset = MediaAsset.new(name: "Imagen tienda", checksum: Digest::SHA256.hexdigest("imagen"), uploaded_by: @admin)
    file = Rack::Test::UploadedFile.new(StringIO.new("imagen"), "image/png", original_filename: "foto.png")
    asset.file.attach(file)
    assert asset.save, asset.errors.full_messages.join(", ")
    get admin_media_asset_path(asset)
    assert_response :success
    patch admin_media_asset_path(asset), params: {media_asset: {name: "Imagen nueva", alt_text: "Producto paraguayo"}}
    assert_response :see_other
    assert_equal "Producto paraguayo", asset.reload.alt_text
    banner = MarketplaceBanner.create!(title: "Banner usa imagen", placement: "home_carousel")
    banner.desktop_image.attach(asset.file.blob)
    assert_not asset.destroy
    assert MediaAsset.exists?(asset.id)
    banner.desktop_image.purge
    delete admin_media_asset_path(asset)
    assert_response :see_other
    assert_not MediaAsset.exists?(asset.id)
  end
end
