class OrderPolicy < ApplicationPolicy
  def show? = manage_store?(record.store) || (user.present? && record.checkout.user_id == user.id)
  def index? = user.present? && (user.seller? || user.super_admin?)
  def update? = manage_store?(record.store)
  class Scope
    def initialize(user, scope)
      @user, @scope = user, scope
    end
    def resolve
      return @scope.none unless @user
      return @scope.all if @user.super_admin?
      own = @scope.joins(:checkout).where(checkouts: {user_id: @user.id})
      return own unless @user.seller?
      own.or(@scope.joins(:checkout).where(store_id: @user.stores.approved.select(:id)))
    end
  end
end
