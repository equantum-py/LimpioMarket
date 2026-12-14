module Admin
  class DashboardController < BaseController
    def index
      @period = %w[7 30 90].include?(params[:days].to_s) ? params[:days].to_i : 30
      @since = @period.days.ago.beginning_of_day
      @orders_scope = Order.where(created_at: @since..Time.current)
      @sales_scope = @orders_scope.where.not(status: "cancelled")
      @total_sales = @sales_scope.sum("subtotal_pyg + delivery_pyg")
      @commissions = @sales_scope.sum(:commission_pyg)
      @order_count = @orders_scope.count
      @average_ticket = @sales_scope.count.zero? ? 0 : @total_sales / @sales_scope.count
      @approved_stores = Store.approved.count
      @pending_stores = Store.pending.count
      @published_products = Product.joins(:store).where(active: true, stores: { status: Store.statuses[:approved] }).count
      @users = User.count
      @recent_orders = @orders_scope.includes(:store).order(created_at: :desc).limit(6)
      @top_stores = Store.joins(:orders).where(orders: { created_at: @since..Time.current })
        .where.not(orders: { status: "cancelled" }).group("stores.id", "stores.name")
        .order(Arel.sql("SUM(orders.subtotal_pyg + orders.delivery_pyg) DESC")).limit(5)
        .pluck("stores.name", Arel.sql("SUM(orders.subtotal_pyg + orders.delivery_pyg)"))
      @top_products = OrderItem.joins(:order)
        .where(orders: { created_at: @since..Time.current }).where.not(orders: { status: "cancelled" })
        .group(:product_name).order(Arel.sql("SUM(order_items.quantity) DESC"))
        .limit(5).sum(:quantity)
      @timeline = @sales_scope.group(Arel.sql("DATE(orders.created_at AT TIME ZONE 'UTC' AT TIME ZONE 'America/Asuncion')"))
        .order(Arel.sql("DATE(orders.created_at AT TIME ZONE 'UTC' AT TIME ZONE 'America/Asuncion')"))
        .sum("subtotal_pyg + delivery_pyg")
      @orders_timeline = @orders_scope.group(Arel.sql("DATE(orders.created_at AT TIME ZONE 'UTC' AT TIME ZONE 'America/Asuncion')"))
        .order(Arel.sql("DATE(orders.created_at AT TIME ZONE 'UTC' AT TIME ZONE 'America/Asuncion')"))
        .count
      @pending_orders = @orders_scope.where(status: "pending").count
      @out_of_stock = ProductVariant.where(stock: 0).count
    end
  end
end
