module Seller
  class DashboardController < ApplicationController
    before_action :authenticate_user!

    def index
      return head :forbidden unless current_user.seller?
      @stores = current_user.stores.approved.order(:name)
      @store_scope = params[:store_id].present? ? @stores.where(id: params[:store_id]) : @stores
      @orders_scope = Order.where(store_id: @store_scope.select(:id))
      @new_orders = @orders_scope.where(status: "pending").count
      @pending_orders = @orders_scope.where(status: %w[confirmed preparing ready_for_pickup in_transit]).count
      @month_sales = @orders_scope.where(status: "delivered", created_at: Time.current.beginning_of_month..Time.current.end_of_month).sum("subtotal_pyg + delivery_pyg")
      @products_count = Product.where(store_id: @store_scope.select(:id), active: true).count
      @out_of_stock = Product.where(store_id: @store_scope.select(:id), id: ProductVariant.where(stock: 0).select(:product_id)).distinct.count
      @recent_orders = @orders_scope.includes(:store).order(created_at: :desc).limit(5)
    end
  end
end
