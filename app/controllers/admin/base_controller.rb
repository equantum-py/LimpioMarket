module Admin
  class BaseController < ApplicationController
    before_action :authenticate_user!
    before_action :require_super_admin!

    private

    def require_super_admin!
      head :forbidden unless current_user.super_admin?
    end
  end
end
