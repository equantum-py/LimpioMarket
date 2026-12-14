module Seller
  class ProductsController < ApplicationController
    before_action :authenticate_user!
    before_action :require_seller
    before_action :load_product, only: [:edit, :update, :destroy]
    rescue_from Pundit::NotAuthorizedError, with: -> { head :forbidden }

    def index
      @products = Product.where(store_id: stores.select(:id)).includes(:store, :product_variants).order(:name)
      @total_products = @products.count
      @page = [[params[:page].to_i, 1].max, 100000].min
      @products = @products.limit(25).offset((@page - 1) * 25)
      @stores = stores
    end

    def new
      @product = stores.find(params[:store_id]).products.new
      authorize @product, :create?
    end

    def edit
      authorize @product, :update?
    end

    def create
      @product = stores.find(params.require(:store_id)).products.new(product_params)
      authorize @product
      if @product.save
        respond_to do |format|
          format.html { redirect_to edit_seller_product_path(@product), status: :see_other }
          format.json { render json: { id: @product.id }, status: :created }
        end
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      authorize @product
      if @product.update(product_params)
        respond_to do |format|
          format.html { redirect_to edit_seller_product_path(@product), status: :see_other }
          format.json { head :no_content }
        end
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      authorize @product
      begin
        Product.transaction do
          @product.product_variants.destroy_all
          @product.destroy!
        end
        redirect_to seller_products_path, status: :see_other
      rescue ActiveRecord::InvalidForeignKey, ActiveRecord::RecordNotDestroyed, ActiveRecord::RecordInvalid
        redirect_to edit_seller_product_path(@product), alert: "El producto tiene historial de pedidos o inventario. Podés ocultarlo.", status: :see_other
      end
    end

    private

    def require_seller
      head :forbidden unless current_user.seller?
    end

    def stores
      current_user.stores.approved
    end

    def load_product
      @product = Product.where(store_id: stores.select(:id)).find(params[:id])
    end

    def product_params
      params.require(:product).permit(:name, :description, :category_id, :active, images: []).tap do |values|
        files = Array(values.delete(:images)).compact_blank
        next if files.empty?
        raise ActionController::BadRequest unless StorageReadiness.available? && files.size <= 8 && files.all? { |file| MediaUploadSafety.valid?(file) }
        existing = @product&.persisted? ? @product.images.blobs.to_a : []
        raise ActionController::BadRequest if existing.size + files.size > 8
        values[:images] = existing + files
      end
    end
  end
end
