module Admin
  class PreopeningController < BaseController
    def update
      return head :unprocessable_entity unless %w[0 1].include?(params[:enabled])
      return head :service_unavailable unless CmsSchema.available?(:marketplace_contents) && MarketplaceModeChange.table_exists?

      PreopeningMode.change!(enabled: params[:enabled] == "1", actor: current_user)
      Rails.logger.info("[marketplace-mode] changed actor_id=#{current_user.id} preopening=#{params[:enabled]}")
      redirect_to admin_contents_path, notice: "Modo #{params[:enabled] == '1' ? 'preapertura activado' : 'comercial activado'}.", status: :see_other
    end
  end
end
