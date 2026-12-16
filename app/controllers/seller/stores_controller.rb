module Seller
  class StoresController < ApplicationController
    before_action :authenticate_user!
    before_action :require_seller!
    before_action :load_store, only: [:edit, :update]

    def index
      @stores = current_user.stores.approved.order(:name)
    end

    def edit; end

    def update
      if @store.update(store_params)
        redirect_to seller_stores_path, notice: "Datos de tu tienda guardados.", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def require_seller!
      head :forbidden unless current_user.seller?
    end

    def load_store
      @store = current_user.stores.approved.find(params[:id])
    end

    def store_params
      params.require(:store).permit(:name, :description, :address, :opening_hours, :contact, :logo, :cover).tap do |values|
        [:logo, :cover].each do |field|
          next unless values[field].present?
          raise ActionController::BadRequest unless StorageReadiness.available? && MediaUploadSafety.valid?(values[field])
        end
      end
    end
  end
end
