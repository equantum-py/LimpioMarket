module Seller
  class InventoryController < ApplicationController
    before_action :authenticate_user!
    before_action :require_seller!
    rescue_from Pundit::NotAuthorizedError, with: -> { head :forbidden }

    def index
      @stores = current_user.stores.approved
      @variants = ProductVariant.where(store_id: @stores.select(:id))
        .includes(product: :store).order(:store_id, :id)
      if params[:filter] == "low"
        @variants = @variants.where(stock: 1..5)
      elsif params[:filter] == "empty"
        @variants = @variants.where(stock: 0)
      end
      @total_variants = @variants.count
      @page = [[params[:page].to_i, 1].max, 100000].min
      @variants = @variants.limit(25).offset((@page - 1) * 25)
    end

    def update
      variant = ProductVariant.where(store_id: current_user.stores.approved.select(:id)).find(params[:id])
      InventoryAdjuster.call(
        variant: variant, user: current_user,
        delta: params.require(:adjustment).fetch(:delta),
        reason: params.require(:adjustment).fetch(:reason),
        note: params.require(:adjustment).permit(:note)[:note]
      )
      redirect_to seller_inventory_index_path, notice: "Inventario actualizado."
    rescue InventoryAdjuster::InvalidAdjustment, ActiveRecord::RecordInvalid => e
      redirect_to seller_inventory_index_path, alert: "Ajuste inválido: #{e.message}", status: :see_other
    end

    private

    def require_seller!
      head :forbidden unless current_user.seller?
    end
  end
end
