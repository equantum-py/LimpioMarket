module Admin
  class CategoriesController < BaseController
    before_action :set_category, only: [:edit, :update, :destroy]

    def index
      @categories = Category.includes(:parent).order(:position, :name)
      @category = Category.new
    end

    def create
      @category = Category.new(category_params)
      if @category.save
        redirect_to admin_categories_path, notice: "Categoría creada."
      else
        @categories = Category.includes(:parent).order(:position, :name)
        render :index, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @category.update(category_params)
        redirect_to admin_categories_path, notice: "Categoría actualizada."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @category.products.exists? || @category.children.exists?
        redirect_to admin_categories_path, alert: "La categoría tiene productos o subcategorías y no se puede eliminar."
      else
        @category.destroy!
        redirect_to admin_categories_path, notice: "Categoría eliminada."
      end
    end

    private

    def set_category
      @category = Category.find(params[:id])
    end

    def category_params
      params.require(:category).permit(:name, :parent_id, :position, :active)
    end
  end
end
