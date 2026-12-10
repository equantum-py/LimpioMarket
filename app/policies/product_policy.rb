class ProductPolicy < ApplicationPolicy
  def show? = (record.active? && record.store.approved?) || manage_store?(record.store)
  def create? = manage_store?(record.store)
  def update? = manage_store?(record.store)
  def destroy? = manage_store?(record.store)
  class Scope
    def initialize(user, scope)
      @user, @scope = user, scope
    end
    def resolve
      return @scope.all if @user&.super_admin?
      public_products = @scope.joins(:store).where(active: true, stores: {status: Store.statuses[:approved]})
      return public_products unless @user&.seller?
      public_products.or(@scope.joins(:store).where(store_id: @user.store_memberships.select(:store_id), stores: {status: Store.statuses[:approved]}))
    end
  end
end
