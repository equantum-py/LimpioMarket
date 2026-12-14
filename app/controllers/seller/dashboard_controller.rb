module Seller
  class DashboardController < ApplicationController
    before_action :authenticate_user!
    def index
      return head :forbidden unless current_user.seller?
      @stores = current_user.stores.approved.order(:name)
      @products = Product.where(store_id: @stores.select(:id)).includes(:store, :product_variants).order(:name)
      @orders = Order.where(store_id: @stores.select(:id)).count
      @low_stock = ProductVariant.where(product_id: @products.select(:id)).where(stock: 0..5).count
    end
  end
end
