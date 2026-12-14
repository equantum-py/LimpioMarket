module Admin
  class UsersController < BaseController
    before_action :set_user, only: [:edit, :update]

    def index
      scope = User.order(created_at: :desc)
      scope = scope.where(role: :customer) if params[:role] == "customer"
      if params[:q].present?
        scope = scope.where("users.email ILIKE ?", "%#{User.sanitize_sql_like(params[:q].to_s.strip)}%")
      end
      @total_users = scope.count
      @page = [[params[:page].to_i, 1].max, 100000].min
      @users = scope.limit(25).offset((@page - 1) * 25)
    end

    def edit
      @memberships = @user.store_memberships.includes(:store).order(:id)
      @stores = Store.order(:name)
    end

    def update
      attributes = params.require(:user).permit(:role)
      if @user == current_user && attributes[:role].present? && attributes[:role] != @user.role
        @user.errors.add(:role, "no podés cambiar tu propio rol")
        load_edit_data
        return render :edit, status: :unprocessable_entity
      end
      if @user.update(attributes)
        redirect_to edit_admin_user_path(@user), notice: "Usuario actualizado."
      else
        load_edit_data
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_user
      @user = User.find(params[:id])
    end

    def load_edit_data
      @memberships = @user.store_memberships.includes(:store).order(:id)
      @stores = Store.order(:name)
    end
  end
end
