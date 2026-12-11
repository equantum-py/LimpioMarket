class HomeController < ApplicationController
  def index
    @categories = Category.order(:name).limit(12)
    @products = Product.joins(:store).where(active: true, stores: {status: Store.statuses[:approved]}).includes(:store, :product_variants).with_attached_images.order(created_at: :desc)
    @products = @products.where("products.name ILIKE ?", "%#{Product.sanitize_sql_like(params[:q].to_s.strip)}%") if params[:q].present?
    @products = @products.where(category_id: params[:category]) if params[:category].present?
    @products = @products.limit(12)
    @stores = Store.approved.order(:name).limit(8)
  end
end
