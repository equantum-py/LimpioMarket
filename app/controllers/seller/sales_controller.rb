module Seller
  class SalesController < ApplicationController
    before_action :authenticate_user!

    def index
      return head :forbidden unless current_user.seller?
      @stores = current_user.stores.approved
      @orders = Order.where(store_id: @stores.select(:id), status: "delivered")
      @period = [7, 30, 90].include?(params[:days].to_i) ? params[:days].to_i : 30
      @orders = @orders.where(created_at: @period.days.ago..Time.current)
      @sales = @orders.sum("subtotal_pyg + delivery_pyg")
      @count = @orders.count
      @best_products = OrderItem.where(order_id: @orders.select(:id))
        .group(:product_name).order(Arel.sql("SUM(order_items.quantity) DESC")).limit(5).sum(:quantity)
    end
  end
end
