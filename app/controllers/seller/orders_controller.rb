require "csv"

module Seller
  class OrdersController < ApplicationController
    before_action :authenticate_user!
    before_action :require_commercial_access!
    rescue_from Pundit::NotAuthorizedError, with: -> { head :forbidden }

    def index
      @orders = filtered_orders
      @total_orders = @orders.count
      @new_orders = scoped_orders.where(status: "pending").count
      respond_to do |format|
        format.html do
          @page = [[params[:page].to_i, 1].max, 100000].min
          @orders = @orders.includes(:store, checkout: :user)
            .order(Arel.sql("CASE orders.status WHEN 'pending' THEN 0 WHEN 'confirmed' THEN 1 WHEN 'preparing' THEN 2 WHEN 'ready_for_pickup' THEN 3 WHEN 'in_transit' THEN 4 ELSE 5 END"), created_at: :desc)
            .limit(25).offset((@page - 1) * 25)
        end
        format.csv do
          response.headers["Cache-Control"] = "private, no-store"
          response.headers["Content-Disposition"] = 'attachment; filename="pedidos-limpiomarket.csv"'
          csv = CSV.generate(col_sep: ";", write_bom: true) do |sheet|
            sheet << %w[Pedido Fecha Comercio Cliente Importe_Gs Estado Entrega Pago]
            @orders.includes(:store, checkout: :user).order(created_at: :desc).find_each do |order|
              sheet << [order.id, order.created_at.in_time_zone("America/Asuncion").strftime("%Y-%m-%d %H:%M"),
                order.store.name, order.checkout.user.email, order.total_pyg, order.status, order.fulfillment, order.payment_method]
            end
          end
          render plain: csv, content_type: "text/csv; charset=utf-8"
        end
      end
    end

    def show
      @order = scoped_orders.includes(:store, :order_events, checkout: :user, order_items: {product_variant: :product}).find(params[:id])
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
      redirect_back fallback_location: seller_order_path(@order), notice: "Pedido actualizado.", status: :see_other
    rescue OrderTransition::InvalidTransition
      redirect_to seller_order_path(@order), alert: "Transición de estado no permitida.", status: :see_other
    end

    private

    def require_commercial_access!
      head :forbidden unless current_user.seller? || current_user.super_admin?
    end

    def filtered_orders
      scope = scoped_orders
      scope = scope.where(status: params[:status]) if Order::STATUSES.include?(params[:status])
      if params[:q].present?
        q = params[:q].to_s.strip.first(100)
        ids = OrderItem.joins(product_variant: :product)
          .where("order_items.product_name ILIKE :q OR product_variants.sku ILIKE :q OR products.name ILIKE :q", q: "%#{Order.sanitize_sql_like(q)}%").select(:order_id)
        emails = Checkout.joins(:user).where("users.email ILIKE ?", "%#{Order.sanitize_sql_like(q)}%").select(:id)
        filters = ["orders.id IN (#{ids.to_sql})", "orders.checkout_id IN (#{emails.to_sql})"]
        filters << "orders.id = #{q.to_i}" if q.match?(/\A[0-9]+\z/)
        scope = scope.where(filters.join(" OR "))
      end
      if params[:from].present? && (day = Date.iso8601(params[:from]) rescue nil)
        scope = scope.where("orders.created_at >= ?", day.beginning_of_day)
      end
      if params[:to].present? && (day = Date.iso8601(params[:to]) rescue nil)
        scope = scope.where("orders.created_at <= ?", day.end_of_day)
      end
      scope
    end

    def scoped_orders
      current_user.super_admin? ? Order.all : Order.where(store_id: current_user.stores.approved.select(:id))
    end
  end
end
