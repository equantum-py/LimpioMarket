class HomeController < ApplicationController
  def index
    @footer_pages = CmsSchema.available?(:content_pages) ? ContentPage.live.order(:title).limit(12) : []
    @home_sections = CmsSchema.available?(:home_sections) ? HomeSection.live.to_a : []
    @home_sections.reject! { |s| s.kind.in?(%w[featured_products selected_products newest_products]) } if params[:q].present? || params[:category].present?
    @section_kinds = @home_sections.map(&:kind)
    @first_dynamic_categories = @home_sections.find { |s| s.kind == "featured_categories" }&.id
    @first_dynamic_stores = @home_sections.find { |s| s.kind == "featured_stores" }&.id
    @first_dynamic_products = @home_sections.find { |s| s.kind.in?(%w[featured_products selected_products newest_products]) }&.id
    @hero_content = CmsSchema.available?(:marketplace_contents) ? MarketplaceContent.hero : nil
    @announcement_content = CmsSchema.available?(:marketplace_contents) ? MarketplaceContent.find_by(key: "home_announcement", active: true) : nil
    @carousel_banners = CmsSchema.available?(:marketplace_banners) ? MarketplaceBanner.visible.where(placement: "home_carousel").ordered.limit(8) : []
    @secondary_banners = CmsSchema.available?(:marketplace_banners) ? MarketplaceBanner.visible.where(placement: "home_secondary").ordered.limit(4) : []
    @campaign_banners = CmsSchema.available?(:marketplace_banners) ? MarketplaceBanner.visible.where(placement: "campaign").ordered.limit(4) : []
    @category_banners = []
    @store_banners = CmsSchema.available?(:marketplace_banners) ? MarketplaceBanner.visible.joins(:store).where(placement: "store", stores: { status: Store.statuses[:approved] }).ordered.limit(4) : []
    @categories = Category.visible.order(*(Category.column_names.include?("position") ? [:position, :name] : [:name])).limit(12)
    @products = Product.joins(:store, :category)
      .where(active: true, stores: { status: Store.statuses[:approved] })
      .includes(:store, :product_variants).order(created_at: :desc)
    @products = @products.where(categories: { active: true }) if Category.column_names.include?("active")
    @products = @products.where("products.name ILIKE ?", "%#{Product.sanitize_sql_like(params[:q].to_s.strip)}%") if params[:q].present?
    if params[:category].present?
      category = Category.visible.find_by(id: params[:category])
      @category_banners = MarketplaceBanner.visible.where(placement: "category", category_id: category.id).ordered.limit(4) if category && CmsSchema.available?(:marketplace_banners)
      ids = []
      if category
        pending = [category.id]
        while pending.any?
          ids.concat(pending)
          break unless Category.column_names.include?("parent_id")
          pending = Category.visible.where(parent_id: pending).pluck(:id)
        end
      end
      @products = @products.where(category_id: ids)
    end
    # Never query Active Storage tables if persistent storage is disabled or not migrated.
    @products = @products.with_attached_images if StorageReadiness.available?
    @products = @products.limit(12)
    @stores = Store.approved.order(:name).limit(8)
  end
end
