require "digest"

module Admin
  class MediaAssetsController < BaseController
    before_action :set_asset, only: [:show, :edit, :update, :destroy]

    def index
      scope = MediaAsset.with_attached_file.order(created_at: :desc)
      scope = scope.where("name ILIKE ?", "%#{MediaAsset.sanitize_sql_like(params[:q].to_s.strip)}%") if params[:q].present?
      @assets = scope.limit(100)
    end

    def show; end

    def lookup
      @assets = MediaAsset.with_attached_file.order(created_at: :desc).limit(60)
      render :lookup, layout: false
    end
    def edit; end
    def new
      @asset = MediaAsset.new
    end

    def create
      files = Array(params.dig(:media_asset, :files)).compact.reject(&:blank?)
      return render_upload_error("Seleccioná al menos un archivo.") if files.empty?
      return render_upload_error("No se pueden subir más de 10 imágenes a la vez.") if files.size > 10
      return render_upload_error("El almacenamiento de archivos no está configurado.") if Rails.configuration.active_storage.service == :disabled
      rejected = []
      saved = []
      files.each do |upload|
        unless upload.respond_to?(:tempfile) && MediaUploadSafety.valid?(upload)
          rejected << upload.original_filename
          next
        end
        checksum = Digest::SHA256.file(upload.tempfile.path).hexdigest
        if MediaAsset.exists?(checksum: checksum)
          rejected << "#{upload.original_filename} (ya existe)"
          next
        end
        asset = MediaAsset.new(name: upload.original_filename.to_s.first(140), alt_text: params.dig(:media_asset, :alt_text).to_s.first(250), checksum: checksum, uploaded_by: current_user)
        asset.file.attach(upload)
        if asset.save
          saved << asset.id
        else
          rejected << "#{upload.original_filename}: #{asset.errors.full_messages.to_sentence}"
        end
      end
      if saved.any?
        redirect_to admin_media_assets_path, notice: "#{saved.length} imágenes cargadas. #{rejected.join(', ')}", status: :see_other
      else
        render_upload_error(rejected.join(", ").presence || "No se pudo guardar ningún archivo.")
      end
    end

    def update
      data = params.require(:media_asset)
      attributes = data.permit(:name, :alt_text)
      replacement = data[:replacement]
      if replacement.present?
        if @asset.used_by.any? || @asset.home_sections.exists? || @asset.shared_pages.exists?
          @asset.errors.add(:file, "está en uso; no puede reemplazarse sin afectar otros contenidos")
          return render :edit, status: :unprocessable_entity
        end
        unless MediaUploadSafety.valid?(replacement)
          @asset.errors.add(:file, "debe ser JPG, PNG o WebP de hasta 5 MB")
          return render :edit, status: :unprocessable_entity
        end
        digest = Digest::SHA256.file(replacement.tempfile.path).hexdigest
        if MediaAsset.where(checksum: digest).where.not(id: @asset.id).exists?
          @asset.errors.add(:file, "ya existe en la biblioteca")
          return render :edit, status: :unprocessable_entity
        end
        attributes[:checksum] = digest
        @asset.assign_attributes(attributes)
        @asset.file.attach(replacement)
        saved = @asset.save
      else
        saved = @asset.update(attributes)
      end
      if saved
        redirect_to admin_media_asset_path(@asset), notice: "Imagen actualizada.", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @asset.destroy
        redirect_to admin_media_assets_path, notice: "Imagen eliminada.", status: :see_other
      else
        redirect_to admin_media_assets_path, alert: @asset.errors.full_messages.to_sentence, status: :see_other
      end
    end

    private

    def set_asset
      @asset = MediaAsset.find(params[:id])
    end

    def render_upload_error(message)
      @asset = MediaAsset.new
      @error_message = message
      render :new, status: :unprocessable_entity
    end
  end
end
