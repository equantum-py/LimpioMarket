class CheckoutsController < ApplicationController
  before_action :authenticate_user!
  def create
    return head :forbidden if PreopeningMode.enabled?
    return head :forbidden unless current_user.customer?
    lines = params.require(:items).map { |item| item.permit(:variant_id, :quantity).to_h }
    checkout = CheckoutCreator.call(user: current_user, items: lines)
    render json: {id: checkout.id}, status: :created
  rescue CheckoutCreator::InvalidPurchase, ActiveRecord::RecordNotFound
    head :unprocessable_entity
  end
end
