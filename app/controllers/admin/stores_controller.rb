module Admin
  class StoresController < BaseController
    before_action :set_store, only: [:show, :edit, :update]

    def index
      scope = Store.order(created_at: :desc)
      scope = scope.where(status: params[:status]) if Store.statuses.key?(params[:status])
      scope = scope.where("name ILIKE ?", "%#{Store.sanitize_sql_like(params[:q].to_s.strip)}%") if params[:q].present?
      @total_stores = scope.count
      @page = [[params[:page].to_i, 1].max, 100000].min
      @stores = scope.limit(25).offset((@page - 1) * 25)
    end

    def show
      @memberships = @store.store_memberships.includes(:user).order(:id)
    end

    def new
      @store = Store.new
    end

    def create
      @store = Store.new(store_params)
      if @store.save
        redirect_to admin_store_path(@store), notice: "Comercio creado."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit; end

    def update
      if @store.update(store_params)
        redirect_to admin_store_path(@store), notice: "Comercio actualizado."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_store
      @store = Store.find(params[:id])
    end

    def store_params
      params.require(:store).permit(:name, :status, :commission_bps, :description, :address, :contact, :opening_hours, :logo, :cover).tap do |values|
        [:logo, :cover].each do |key|
          next unless values[key].present?
          raise ActionController::BadRequest unless StorageReadiness.available? && MediaUploadSafety.valid?(values[key])
        end
      end
    end
  end
end
