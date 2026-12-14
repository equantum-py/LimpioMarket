module Admin
  class HomeSectionsController < BaseController
    before_action :find_section, only: [:show, :edit, :update, :destroy, :move]

    def index
      @sections = HomeSection.order(:position, :id)
    end

    def show; end

    def new
      @section = HomeSection.new(kind: "featured_products", item_limit: 8)
    end

    def edit; end

    def create
      @section = HomeSection.new(section_params)
      @section.updated_by = current_user
      if @section.save
        redirect_to admin_home_sections_path, notice: "Sección creada.", status: :see_other
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      @section.updated_by = current_user
      if @section.update(section_params)
        redirect_to admin_home_sections_path, notice: "Sección actualizada.", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @section.destroy!
      redirect_to admin_home_sections_path, notice: "Sección eliminada.", status: :see_other
    end

    def reorder
      supplied = params[:ids]
      return head :unprocessable_entity unless supplied.is_a?(Array)
      ids = supplied.map(&:to_s)
      return head :unprocessable_entity unless ids.all? { |id| id.match?(/\A[1-9]\d*\z/) }
      HomeSection.transaction do
        current = HomeSection.order(:position, :id).lock.pluck(:id)
        return head :unprocessable_entity unless ids.map(&:to_i).sort == current.sort
        ids.each_with_index { |id, position| HomeSection.where(id: id).update_all(position: position, updated_by_id: current_user.id, updated_at: Time.current) }
      end
      head :no_content
    end

    def move
      return head :unprocessable_entity unless params[:direction].in?(%w[up down])
      HomeSection.transaction do
        list = HomeSection.order(:position, :id).lock.to_a
        index = list.index { |section| section.id == @section.id }
        step = params[:direction] == "up" ? -1 : 1
        target = index + step
        if target >= 0 && target < list.length
          list[index], list[target] = list[target], list[index]
          list.each_with_index { |section, i| section.update!(position: i, updated_by: current_user) }
        end
      end
      redirect_to admin_home_sections_path, notice: "Orden actualizado.", status: :see_other
    end

    private

    def find_section
      @section = HomeSection.find(params[:id])
    end

    def section_params
      params.require(:home_section).permit(:kind, :title, :description, :position, :item_limit, :published, :media_asset_id, :selected_ids, selected_ids: [])
    end
  end
end
