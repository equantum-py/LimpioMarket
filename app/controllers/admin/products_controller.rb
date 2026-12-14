module Admin
  class ProductsController < BaseController
    def index
      scope = Product.includes(:store, :category, :product_variants).order(created_at: :desc)
      scope = scope.where(store_id: params[:store_id]) if params[:store_id].present?
      if params[:q].present?
        q = "%#{Product.sanitize_sql_like(params[:q].to_s.strip)}%"
        scope = scope.where("products.name ILIKE ?", q)
      end
      scope = scope.where(active: true) if params[:status] == "active"
      scope = scope.where(active: false) if params[:status] == "inactive"
      @stores = Store.order(:name)
      @total_products = scope.count
      @page = [[params[:page].to_i, 1].max, 100000].min
      @products = scope.limit(25).offset((@page - 1) * 25)
    end
  end
end
