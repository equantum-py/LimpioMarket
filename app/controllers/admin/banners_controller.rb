module Admin
  class BannersController < BaseController
    before_action :find_banner, only: [:show, :edit, :update, :destroy, :duplicate, :move]

    def index
      scope = MarketplaceBanner.order(:placement, :position, :id)
      scope = scope.where(placement: params[:placement]) if MarketplaceBanner::PLACEMENTS.include?(params[:placement])
      @banners = scope.includes(:category, :store, desktop_image_attachment: :blob, mobile_image_attachment: :blob).limit(150)
    end

    def show; end

    def new
      @banner = MarketplaceBanner.new(placement: MarketplaceBanner::PLACEMENTS.include?(params[:placement]) ? params[:placement] : "home_carousel", published: true)
    end

    def edit; end

    def create
      attributes = banner_params
      attributes[:published] = true unless params.require(:marketplace_banner).key?(:published)
      @banner = MarketplaceBanner.new(attributes)
      @banner.title = generated_title if @banner.title.blank?
      @banner.position = MarketplaceBanner.where(placement: @banner.placement).maximum(:position).to_i + 1 if params.dig(:marketplace_banner, :position).blank?
      @banner.updated_by = current_user
      unless valid_image_parameters?
        @banner.errors.add(:base, "Imagen inválida: usá JPG, PNG o WebP de hasta 5 MB.")
        return render :new, status: :unprocessable_entity
      end
      unless valid_library_assets?(@banner)
        return render :new, status: :unprocessable_entity
      end
      requested_publication = @banner.published?
      @banner.published = false
      attach_library_assets(@banner)
      persist_banner(@banner, :new, "Banner publicado.", requested_publication: requested_publication)
    end

    def update
      @banner.updated_by = current_user
      unless valid_image_parameters?
        @banner.errors.add(:base, "Imagen inválida: usá JPG, PNG o WebP de hasta 5 MB.")
        return render :edit, status: :unprocessable_entity
      end
      unless valid_library_assets?(@banner)
        return render :edit, status: :unprocessable_entity
      end
      @banner.assign_attributes(banner_params)
      @banner.title = generated_title if @banner.title.blank?
      requested_publication = @banner.published?
      @banner.published = false
      attach_library_assets(@banner)
      persist_banner(@banner, :edit, "Banner actualizado.", requested_publication: requested_publication)
    end

    def destroy
      @banner.destroy!
      redirect_to admin_banners_path, notice: "Banner eliminado.", status: :see_other
    end

    def duplicate
      copy = @banner.dup
      copy.title = "#{@banner.title} (copia)"
      copy.published = false
      copy.updated_by = current_user
      copy.desktop_image.attach(@banner.desktop_image.blob) if @banner.desktop_image.attached?
      copy.mobile_image.attach(@banner.mobile_image.blob) if @banner.mobile_image.attached?
      copy.save!
      redirect_to edit_admin_banner_path(copy), notice: "Copia guardada como borrador.", status: :see_other
    end

    def reorder
      placement = params[:group].to_s
      supplied = params[:ids]
      return head :unprocessable_entity unless MarketplaceBanner::PLACEMENTS.include?(placement) && supplied.is_a?(Array)
      ids = supplied.map(&:to_s)
      return head :unprocessable_entity unless ids.all? { |id| id.match?(/\A[1-9]\d*\z/) }
      MarketplaceBanner.transaction do
        existing = MarketplaceBanner.where(placement: placement).order(:position, :id).lock.pluck(:id)
        return head :unprocessable_entity unless ids.map(&:to_i).sort == existing.sort
        ids.each_with_index do |id, index|
          MarketplaceBanner.where(id: id).update_all(position: index, updated_by_id: current_user.id, updated_at: Time.current)
        end
      end
      head :no_content
    end

    def move
      direction = params[:direction].to_s
      return head :unprocessable_entity unless %w[up down].include?(direction)
      MarketplaceBanner.transaction do
        target = MarketplaceBanner.where(placement: @banner.placement)
          .where(direction == "up" ? "position < ? OR (position = ? AND id < ?)" : "position > ? OR (position = ? AND id > ?)",
            @banner.position, @banner.position, @banner.id)
          .order(direction == "up" ? { position: :desc, id: :desc } : { position: :asc, id: :asc }).first
        if target
          previous = @banner.position
          @banner.update!(position: target.position, updated_by: current_user)
          target.update!(position: previous, updated_by: current_user)
          if previous == target.position
            ids = MarketplaceBanner.where(placement: @banner.placement).order(:position, :id).pluck(:id)
            ids.delete(@banner.id)
            target_index = ids.index(target.id)
            ids.insert(direction == "up" ? target_index : target_index + 1, @banner.id)
            ids.each_with_index { |id, i| MarketplaceBanner.where(id: id).update_all(position: i) }
          end
        end
      end
      redirect_to admin_banners_path, notice: "Orden actualizado.", status: :see_other
    end

    private

    def find_banner
      @banner = MarketplaceBanner.find(params[:id])
    end

    def generated_title
      "Banner #{Time.current.strftime('%d/%m/%Y %H:%M')}"
    end

    # Storage MarketService cannot read/write objects while PostgreSQL is in a
    # transaction. Always stage a banner as unpublished, commit attachments,
    # verify the remote bytes, then publish as the final step.
    def persist_banner(banner, template, notice, requested_publication:)
      removing_desktop = params["remove_desktop_image"] == "1" &&
        params.dig(:marketplace_banner, :desktop_image).blank? && params[:desktop_asset_id].blank?
      if requested_publication && (!banner.desktop_image.attached? || removing_desktop)
        banner.errors.add(:desktop_image, "es obligatoria para publicar. Seleccioná una imagen Desktop.")
        return render template, status: :unprocessable_entity
      end
      banner.published = false
      requested = [:desktop_image, :mobile_image].select do |name|
        params.dig(:marketplace_banner, name).present? ||
          params["#{name.to_s.sub('_image', '')}_asset_id"].present?
      end

      unless banner.save
        return render template, status: :unprocessable_entity
      end

      banner.reload
      required_images = requested.dup
      required_images << :desktop_image if requested_publication
      required_images.uniq.each do |name|
        image = banner.public_send(name)
        unless image.attached? && image.blob.persisted? && image.blob.service.exist?(image.blob.key)
          banner.errors.add(:base, "No se pudo verificar la imagen #{name == :desktop_image ? 'Desktop' : 'Mobile'} en el almacenamiento. La campaña quedó sin publicar.")
          return render template, status: :unprocessable_entity
        end
      end

      banner.update!(published: requested_publication)
      purge_removed_images(banner)
      redirect_to admin_banners_path, notice: notice, status: :see_other
    rescue ActiveStorage::IntegrityError, ActiveStorage::FileNotFoundError,
           ActiveStorage::Service::MarketService::Unavailable, ActiveRecord::RecordNotSaved,
           ActiveRecord::RecordInvalid, IOError, Timeout::Error => error
      Rails.logger.error("[banner-upload] #{error.class}: #{error.message}")
      banner.update_columns(published: false) if banner.persisted? && banner.published?
      status = error.message[/Storage (?:insert|read|delete) HTTP \d+/]
      banner.errors.add(:base, ["No se pudieron guardar las imágenes.", status, "La campaña no fue publicada."].compact.join(" "))
      render template, status: :unprocessable_entity
    end

    def valid_library_assets?(banner)
      uploads_present = [:desktop_image, :mobile_image].any? { |key| params.dig(:marketplace_banner, key).present? }
      library_ids = [:desktop_asset_id, :mobile_asset_id].filter_map { |key| params[key].presence }
      if (uploads_present || library_ids.any? || banner.published?) && !StorageReadiness.available?
        banner.errors.add(:base, "El almacenamiento de imágenes no está disponible. No se guardaron archivos.")
        return false
      end
      library_ids.each do |id|
        asset = MediaAsset.find_by(id: id)
        unless asset&.file&.attached?
          banner.errors.add(:base, "La imagen de la biblioteca no está disponible.")
          return false
        end
      end
      true
    end

    def attach_library_assets(banner)
      { desktop_asset_id: :desktop_image, mobile_asset_id: :mobile_image }.each do |param, attachment_name|
        next if params[param].blank? || params.dig(:marketplace_banner, attachment_name).present?
        asset = MediaAsset.find_by(id: params[param])
        banner.public_send(attachment_name).attach(asset.file.blob) if asset&.file&.attached?
      end
    end

    def purge_removed_images(banner)
      [:desktop_image, :mobile_image].each do |name|
        next unless params["remove_#{name}"] == "1"
        next if params.dig(:marketplace_banner, name).present?
        next if params["#{name.to_s.sub('_image', '')}_asset_id"].present?
        banner.public_send(name).purge if banner.public_send(name).attached?
      end
    end

    def valid_image_parameters?
      attrs = params[:marketplace_banner]
      return false unless attrs
      [:desktop_image, :mobile_image].all? do |key|
        attrs[key].blank? || MediaUploadSafety.valid?(attrs[key])
      end
    end

    def banner_params
      params.require(:marketplace_banner).permit(:title, :description, :button_label, :button_url, :placement,
        :category_id, :store_id, :position, :published, :starts_at, :ends_at, :desktop_image, :mobile_image)
    end
  end
end
