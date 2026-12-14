class CmsPolicy < ApplicationPolicy
  def manage?
    user.present? && user.super_admin?
  end
end
