module Seller
  class OrdersController < ApplicationController
    before_action :authenticate_user!
    after_action :verify_authorized
    rescue_from Pundit::NotAuthorizedError, with: -> { head :forbidden }
    def show
      order = Order.where(store_id: current_user.stores.approved.select(:id)).find(params[:id])
      authorize order
      render json: order.as_json(only: [:id, :status, :subtotal_pyg, :delivery_pyg])
    end
  end
end
