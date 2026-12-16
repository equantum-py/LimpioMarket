module Seller
  class ProductsController < ApplicationController
    before_action :authenticate_user!
    before_action :require_seller
    before_action :load_product, only: [:edit, :update, :destroy, :quick_update]
    rescue_from Pundit::NotAuthorizedError, with: -> { head :forbidden }

    def index
      @stores = stores
      @products = Product.where(store_id: stores.select(:id)).includes(:store, :product_variants).order(:name)
      @products = @products.where(store_id: stores.where(id: params[:store_id]).select(:id)) if params[:store_id].present?
      @products = @products.where("products.name ILIKE ?", "%#{Product.sanitize_sql_like(params[:q].to_s.strip.first(100))}%") if params[:q].present?
      @total_products = @products.count
      @page = [[params[:page].to_i, 1].max, 100000].min
      @products = @products.limit(25).offset((@page - 1) * 25)
    end

    def new
      @product = stores.find(params[:store_id].presence || stores.first&.id).products.new
      authorize @product, :create?
    end

    def edit
      authorize @product, :update?
    end

    def create
      @product = stores.find(params.require(:store_id)).products.new(product_params)
      authorize @product
      if save_product_with_variant
        redirect_to seller_products_path, notice: "Producto guardado.", status: :see_other
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      authorize @product
      if save_product_with_variant
        redirect_to seller_products_path, notice: "Producto actualizado.", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def quick_update
      authorize @product, :update?
      variant = @product.product_variants.order(:id).first
      raise ActiveRecord::RecordNotFound unless variant
      if params[:price_pyg].present?
        price = Integer(params[:price_pyg], exception: false)
        return redirect_to seller_products_path, alert: "Precio inválido.", status: :see_other unless price && price >= 0
        variant.update!(price_pyg: price)
      end
      if params[:stock].present?
        target = Integer(params[:stock], exception: false)
        return redirect_to seller_products_path, alert: "Stock inválido.", status: :see_other unless target && target >= 0
        delta = target - variant.reload.stock
        InventoryAdjuster.call(variant: variant, user: current_user, delta: delta, reason: "correction", note: "Cambio desde productos") unless delta.zero?
      end
      redirect_to seller_products_path, notice: "Producto actualizado.", status: :see_other
    rescue InventoryAdjuster::InvalidAdjustment, ActiveRecord::RecordInvalid
      redirect_to seller_products_path, alert: "No se pudo actualizar el producto.", status: :see_other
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

    def save_product_with_variant
      attrs = product_params
      initial = params[:simple_variant]
      ok = false
      Product.transaction do
        @product.assign_attributes(attrs)
        unless @product.save
          raise ActiveRecord::Rollback
        end
        if initial.present?
          price = Integer(initial[:price_pyg], exception: false)
          stock = Integer(initial[:stock], exception: false)
          if price.nil? || price.negative? || stock.nil? || stock.negative?
            @product.errors.add(:base, "Ingresá precio y stock válidos.")
            raise ActiveRecord::Rollback
          end
          variant = @product.product_variants.order(:id).first
          if variant
            if !variant.update(price_pyg: price)
              @product.errors.add(:base, variant.errors.full_messages.to_sentence)
              raise ActiveRecord::Rollback
            end
            delta = stock - variant.stock
            InventoryAdjuster.call(variant: variant, user: current_user, delta: delta, reason: "correction", note: "Actualización desde producto") unless delta.zero?
          else
            sku = initial[:sku].presence || "LM-#{@product.store_id}-#{SecureRandom.hex(5).upcase}"
            variant = @product.product_variants.new(sku: sku, price_pyg: price, stock: stock)
            unless variant.save
              @product.errors.add(:base, variant.errors.full_messages.to_sentence)
              raise ActiveRecord::Rollback
            end
          end
        end
        ok = true
      end
      ok
    rescue InventoryAdjuster::InvalidAdjustment, ActiveRecord::RecordInvalid
      @product.errors.add(:base, "No se pudo actualizar el inventario.")
      false
    end
  end
end
