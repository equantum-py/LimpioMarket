module Admin
  class BaseController < ApplicationController
    before_action :authenticate_user!
    before_action :require_super_admin!
    before_action :authorize_cms!, if: :cms_module?
    before_action :ensure_cms_schema!, if: :cms_module?

    private

    def cms_module?
      %w[banners contents media_assets home_sections pages preopening].include?(controller_name)
    end

    def authorize_cms!
      authorize :cms, :manage?
    end

    def ensure_cms_schema!
      table = {
        "banners" => :marketplace_banners,
        "contents" => :marketplace_contents,
        "preopening" => :marketplace_contents,
        "media_assets" => :media_assets,
        "home_sections" => :home_sections,
        "pages" => :content_pages
      }.fetch(controller_name)
      return if CmsSchema.available?(table)

      response.headers["Retry-After"] = "60"
      response.headers["Cache-Control"] = "no-store"
      render plain: "El CMS está temporalmente no disponible: faltan migraciones de PostgreSQL. El catálogo permanece operativo.", status: :service_unavailable
    end

    def require_super_admin!
      head :forbidden unless current_user.super_admin?
    end
  end
end
