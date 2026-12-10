module Seller
  class ProductsController < ApplicationController
    before_action :authenticate_user!
    after_action :verify_authorized
    rescue_from Pundit::NotAuthorizedError, with: -> { head :forbidden }
    def create
      store = current_user.stores.find(params.require(:store_id))
      product = store.products.new(product_params)
      authorize product
      product.save!
      render json: { id: product.id }, status: :created
    end
    def update
      product = current_user.stores.approved.joins(:products).where(products: {id: params[:id]}).first!
        .products.find(params[:id])
      authorize product
      product.update!(product_params)
      head :no_content
    end
    private
    def product_params
      params.require(:product).permit(:name, :description, :category_id, :active)
    end
  end
end
