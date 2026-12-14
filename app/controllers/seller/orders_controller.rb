module Seller
  class OrdersController < ApplicationController
    before_action :authenticate_user!
    before_action :require_commercial_access!
    rescue_from Pundit::NotAuthorizedError, with: -> { head :forbidden }

    def index
      @orders = scoped_orders.includes(:store, checkout: :user).order(created_at: :desc)
      @orders = @orders.where(status: params[:status]) if Order::STATUSES.include?(params[:status])
      if params[:q].present?
        q = params[:q].to_s.strip
        ids = OrderItem.joins(product_variant: :product)
          .where("order_items.product_name ILIKE :q OR product_variants.sku ILIKE :q OR products.name ILIKE :q", q: "%#{Order.sanitize_sql_like(q)}%").select(:order_id)
        emails = Checkout.joins(:user).where("users.email ILIKE ?", "%#{Order.sanitize_sql_like(q)}%").select(:id)
        filters = ["orders.id IN (#{ids.to_sql})", "orders.checkout_id IN (#{emails.to_sql})"]
        if q.match?(/\A[0-9]+\z/)
          filters << "orders.id = #{q.to_i}"
        end
        @orders = @orders.where(filters.join(" OR "))
      end
      if params[:from].present? && (day = Date.iso8601(params[:from]) rescue nil)
        @orders = @orders.where("orders.created_at >= ?", day.beginning_of_day)
      end
      if params[:to].present? && (day = Date.iso8601(params[:to]) rescue nil)
        @orders = @orders.where("orders.created_at <= ?", day.end_of_day)
      end
      @total_orders = @orders.count
      @page = [[params[:page].to_i, 1].max, 100000].min
      @orders = @orders.limit(25).offset((@page - 1) * 25)
    end

    def show
      @order = scoped_orders.includes(:store, :order_events, order_items: {product_variant: :product}).find(params[:id])
      authorize @order, :update?
      respond_to do |format|
        format.html
        format.json { render json: @order.as_json(only: [:id, :status, :subtotal_pyg, :delivery_pyg, :commission_pyg, :fulfillment, :payment_method]) }
      end
    end

    def update
      @order = scoped_orders.find(params[:id])
      authorize @order, :update?
      OrderTransition.call(order: @order, user: current_user, to_status: params.require(:order).fetch(:status))
      redirect_to seller_order_path(@order), notice: "Estado actualizado.", status: :see_other
    rescue OrderTransition::InvalidTransition
      redirect_to seller_order_path(@order), alert: "Transición de estado no permitida.", status: :see_other
    end

    private

    def require_commercial_access!
      head :forbidden unless current_user.seller? || current_user.super_admin?
    end

    def scoped_orders
      if current_user.super_admin?
        Order.all
      else
        Order.where(store_id: current_user.stores.approved.select(:id))
      end
    end
  end
end
