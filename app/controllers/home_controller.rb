class HomeController < ApplicationController
  def index
    @footer_pages = ContentPage.live.order(:title).limit(12)
    @home_sections = HomeSection.live
    @hero_content = MarketplaceContent.hero
    @announcement_content = MarketplaceContent.find_by(key: "home_announcement", active: true)
    @carousel_banners = MarketplaceBanner.visible.where(placement: "home_carousel").ordered.limit(8)
    @secondary_banners = MarketplaceBanner.visible.where(placement: "home_secondary").ordered.limit(4)
    @campaign_banners = MarketplaceBanner.visible.where(placement: "campaign").ordered.limit(4)
    @categories = Category.visible.order(:position, :name).limit(12)
    @products = Product.joins(:store, :category)
      .where(active: true, stores: { status: Store.statuses[:approved] }, categories: { active: true })
      .includes(:store, :product_variants).with_attached_images.order(created_at: :desc)
    @products = @products.where("products.name ILIKE ?", "%#{Product.sanitize_sql_like(params[:q].to_s.strip)}%") if params[:q].present?
    if params[:category].present?
      category = Category.visible.find_by(id: params[:category])
      ids = []
      if category
        pending = [category.id]
        while pending.any?
          ids.concat(pending)
          pending = Category.visible.where(parent_id: pending).pluck(:id)
        end
      end
      @products = @products.where(category_id: ids)
    end
    @products = @products.limit(12)
    @stores = Store.approved.order(:name).limit(8)
  end
end
