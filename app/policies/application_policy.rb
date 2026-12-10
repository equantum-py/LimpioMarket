class ApplicationPolicy
  attr_reader :user, :record
  def initialize(user, record)
    @user, @record = user, record
  end
  def manage_store?(store)
    user.present? && (user.super_admin? || (user.seller? && store.approved? && user.store_memberships.exists?(store_id: store.id)))
  end
  def create? = false
  def update? = false
  def destroy? = false
end
