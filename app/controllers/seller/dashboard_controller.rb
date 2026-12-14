module Seller
  class DashboardController < ApplicationController
    before_action :authenticate_user!
    def index
      return head :forbidden unless current_user.seller?
      @stores = current_user.stores.approved.order(:name)
      @store_scope = @stores
      if params[:store_id].present?
        @store_scope = @stores.where(id: params[:store_id])
      end
      @orders_scope = Order.where(store_id: @store_scope.select(:id))
      @sales_scope = @orders_scope.where.not(status: "cancelled")
      @total_sales = @sales_scope.sum("subtotal_pyg + delivery_pyg")
      @commissions = @sales_scope.sum(:commission_pyg)
      @net_sales = @total_sales - @commissions
      @order_count = @orders_scope.count
      @pending_orders = @orders_scope.where(status: "pending").count
      @preparing_orders = @orders_scope.where(status: "preparing").count
      @delivered_orders = @orders_scope.where(status: "delivered").count
      @products_count = Product.where(store_id: @store_scope.select(:id), active: true).count
      @low_stock = ProductVariant.where(store_id: @store_scope.select(:id), stock: 1..5).count
      @out_of_stock = ProductVariant.where(store_id: @store_scope.select(:id), stock: 0).count
      @recent_orders = @orders_scope.includes(:store).order(created_at: :desc).limit(6)
    end
  end
end
