module Admin
  class DashboardController < BaseController
    def index
      @users = User.count
      @stores = Store.count
      @approved_stores = Store.approved.count
      @pending_stores = Store.pending.count
      @products = Product.count
      @orders = Order.count
    end
  end
end
