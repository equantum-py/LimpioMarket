module Admin
  class InventoryController < BaseController
    def index
      scope = ProductVariant.includes(product: :store).order(:store_id, :id)
      scope = scope.where(store_id: params[:store_id]) if params[:store_id].present?
      scope = scope.where(stock: 0) if params[:filter] == "empty"
      scope = scope.where(stock: 1..5) if params[:filter] == "low"
      @stores = Store.order(:name)
      @total_variants = scope.count
      @page = [[params[:page].to_i, 1].max, 100000].min
      @variants = scope.limit(25).offset((@page - 1) * 25)
    end
  end
end
