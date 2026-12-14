class PagesController < ApplicationController
  def show
    @page = ContentPage.live.find_by!(slug: params[:slug])
  end

  def sitemap
    @pages = ContentPage.live.order(:slug)
    render content_type: "application/xml"
  end
end
