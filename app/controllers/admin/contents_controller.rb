module Admin
  class ContentsController < BaseController
    before_action :set_content, only: [:edit, :update]

    def index
      @contents = MarketplaceContent.where.not(key: PreopeningMode::KEY).order(:position, :key)
      @available_keys = (MarketplaceContent::KEYS - [PreopeningMode::KEY]) - @contents.pluck(:key)
      @mode_history = MarketplaceModeChange.table_exists? ? MarketplaceModeChange.includes(:user).order(created_at: :desc).limit(8) : []
      @mode_fallback_history = PreopeningMode.recent_history.reverse
    end

    def new
      @content = MarketplaceContent.new(key: params[:key])
      return head :not_found unless MarketplaceContent::KEYS.include?(@content.key) && @content.key != PreopeningMode::KEY
      return head :not_found if MarketplaceContent.exists?(key: @content.key)
    end

    def create
      @content = MarketplaceContent.new(content_params)
      return head :forbidden if @content.key == PreopeningMode::KEY
      @content.updated_by = current_user
      unless valid_image_upload?
        @content.errors.add(:image, "debe ser JPG, PNG o WebP y pesar 5 MB o menos")
        return render :new, status: :unprocessable_entity
      end
      if @content.save
        redirect_to admin_contents_path, notice: "Contenido guardado correctamente.", status: :see_other
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit; end

    def update
      @content.updated_by = current_user
      unless valid_image_upload?
        @content.errors.add(:image, "debe ser JPG, PNG o WebP y pesar 5 MB o menos")
        return render :edit, status: :unprocessable_entity
      end
      if @content.update(content_params.except(:key))
        redirect_to admin_contents_path, notice: "Contenido actualizado.", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_content
      @content = MarketplaceContent.find(params[:id])
      head :forbidden if @content.key == PreopeningMode::KEY
    end

    def valid_image_upload?
      upload = params.dig(:marketplace_content, :image)
      upload.blank? || MediaUploadSafety.valid?(upload)
    end

    def content_params
      params.require(:marketplace_content).permit(:key, :title, :body, :button_label, :button_url, :active, :position, :image)
    end
  end
end
