class ProductPolicy < ApplicationPolicy
  def show? = (record.active? && record.store.approved?) || manage_store?(record.store)
  def create? = record.store.approved? && manage_store?(record.store)
  def update? = record.store.approved? && manage_store?(record.store)
  def destroy? = manage_store?(record.store)
  class Scope
    def initialize(user, scope)
      @user, @scope = user, scope
    end
    def resolve
      return @scope.all if @user&.super_admin?
      return @scope.where(store_id: @user.stores.approved.select(:id)) if @user&.seller?
      @scope.joins(:store).where(active: true, stores: {status: Store.statuses[:approved]})
    end
  end
end
