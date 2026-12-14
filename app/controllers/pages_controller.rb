class PagesController < ApplicationController
  def show
    raise ActiveRecord::RecordNotFound unless CmsSchema.available?(:content_pages)
    @page = ContentPage.live.find_by!(slug: params[:slug])
  end

  def sitemap
    @pages = CmsSchema.available?(:content_pages) ? ContentPage.live.order(:slug) : []
    render content_type: "application/xml"
  end
end
