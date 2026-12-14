module Admin
  class BaseController < ApplicationController
    before_action :authenticate_user!
    before_action :require_super_admin!
    before_action :authorize_cms!, if: :cms_module?

    private

    def cms_module?
      %w[banners contents media_assets home_sections pages].include?(controller_name)
    end

    def authorize_cms!
      authorize :cms, :manage?
    end

    def require_super_admin!
      head :forbidden unless current_user.super_admin?
    end
  end
end
