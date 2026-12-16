module Seller
  class VariantsController < ApplicationController
    before_action :authenticate_user!
    before_action :load_product
    rescue_from Pundit::NotAuthorizedError, with: -> { head :forbidden }

    def create
      persist(@product.product_variants.new, variant_params)
    end

    def update
      variant = @product.product_variants.find(params[:id])
      variant.with_lock { persist(variant, variant_params.except(:stock)) }
    end

    def destroy
      variant = @product.product_variants.find(params[:id])
      variant.destroy!
      redirect_to edit_seller_product_path(@product), status: :see_other
    rescue ActiveRecord::InvalidForeignKey, ActiveRecord::RecordNotDestroyed
      redirect_to edit_seller_product_path(@product), alert: "Variante con historial de pedidos o movimientos de inventario. No se puede eliminar.", status: :see_other
    end

    private

    def load_product
      return head :forbidden unless current_user.seller?
      @product = Product.where(store_id: current_user.stores.approved.select(:id)).find(params[:product_id])
      authorize @product, :update?
    end

    def variant_params
      params.require(:product_variant).permit(:sku, :brand, :price_pyg, :stock)
    end

    def persist(variant, attributes)
      if variant.update(attributes)
        redirect_to edit_seller_product_path(@product), status: :see_other
      else
        flash.now[:alert] = variant.errors.full_messages.to_sentence
        @product.errors.add(:base, variant.errors.full_messages.to_sentence)
        render "seller/products/edit", status: :unprocessable_entity
      end
    end
  end
end
