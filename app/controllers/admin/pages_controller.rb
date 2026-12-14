module Admin
  class PagesController < BaseController
    before_action :find_page, only: [:show, :edit, :update, :destroy]

    def index
      @pages = ContentPage.order(created_at: :desc)
    end
    def show; end
    def new
      @page = ContentPage.new
    end
    def edit; end

    def create
      @page = ContentPage.new(page_params)
      @page.updated_by = current_user
      if @page.save
        redirect_to admin_pages_path, notice: "Página guardada.", status: :see_other
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      @page.updated_by = current_user
      if @page.update(page_params)
        redirect_to admin_pages_path, notice: "Página actualizada.", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @page.destroy!
      redirect_to admin_pages_path, notice: "Página eliminada.", status: :see_other
    end

    private

    def find_page
      @page = ContentPage.find(params[:id])
    end
    def page_params
      params.require(:content_page).permit(:title, :slug, :body, :seo_title, :meta_description, :published, :share_media_asset_id)
    end
  end
end
