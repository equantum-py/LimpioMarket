require "csv"
require "digest"

module Seller
  class ImportsController < ApplicationController
    MAX_BYTES = 2.megabytes
    MAX_ROWS = 500
    before_action :authenticate_user!
    before_action :seller_only!

    def new
      @stores = current_user.stores.approved.order(:name)
    end

    def template
      csv = CSV.generate(col_sep: ";") do |sheet|
        sheet << %w[codigo nombre categoria precio_gs stock descripcion publicado]
        sheet << ["SKU-001", "Producto de ejemplo", Category.visible.order(:name).first&.name || "Categoría", 15000, 5, "Descripción opcional", "no"]
      end
      send_data "\uFEFF" + csv, filename: "plantilla-productos-limpiomarket.csv", type: "text/csv; charset=utf-8", disposition: "attachment"
    end

    def create
      @stores = current_user.stores.approved.order(:name)
      @store = @stores.find(params.require(:store_id))
      upload = params[:file]
      raise InvalidImport, "Seleccioná un archivo CSV." unless upload.respond_to?(:read) && File.extname(upload.original_filename).downcase == ".csv"
      raise InvalidImport, "El archivo está vacío o supera 2 MB." unless upload.size.between?(1, MAX_BYTES)
      content = upload.read.force_encoding(Encoding::UTF_8).sub(/\A\uFEFF/, "")
      raise InvalidImport, "El archivo no tiene una codificación válida." unless content.valid_encoding?
      table = CSV.parse(content, headers: true, col_sep: content.lines.first.to_s.include?(";") ? ";" : ",")
      required = %w[codigo nombre categoria precio_gs stock]
      raise InvalidImport, "La plantilla no tiene las columnas necesarias." unless (required - table.headers.map { |h| h.to_s.strip.downcase }).empty?
      raise InvalidImport, "El archivo debe contener entre 1 y 500 productos." unless table.size.between?(1, MAX_ROWS)
      @rows = table.each_with_index.map { |row, index| prepare_row(row.to_h, index + 2) }
      @digest = Digest::SHA256.hexdigest(content)
      @errors = @rows.flat_map { |row| row[:errors].map { |error| "Fila #{row[:line]}: #{error}" } }
      duplicate_codes = @rows.group_by { |row| row[:sku] }.select { |code, items| code.present? && items.size > 1 }.keys
      @errors += duplicate_codes.map { |code| "Código repetido en el archivo: #{code}" }
      if params[:confirm] != "1"
        return render :new, status: (@errors.any? ? :unprocessable_entity : :ok)
      end
      if @errors.any?
        return render :new, status: :unprocessable_entity
      end
      digest = Digest::SHA256.hexdigest(content)
      raise InvalidImport, "Revisá nuevamente el archivo antes de importar." unless ActiveSupport::SecurityUtils.secure_compare(digest, params[:digest].to_s)
      @created = 0
      @updated = 0
      Product.transaction do
        @rows.each do |item|
          product = item[:product] || @store.products.new
          product.assign_attributes(name: item[:name], description: item[:description], category: item[:category], active: item[:published])
          product.save!
          variant = item[:variant] || product.product_variants.new(sku: item[:sku])
          if variant.persisted?
            variant.update!(price_pyg: item[:price])
            delta = item[:stock] - variant.stock
            InventoryAdjuster.call(variant: variant, user: current_user, delta: delta, reason: "correction", note: "Carga masiva") unless delta.zero?
            @updated += 1
          else
            variant.update!(price_pyg: item[:price], stock: item[:stock])
            @created += 1
          end
        end
      end
      redirect_to seller_products_path, notice: "Importación finalizada: #{@created} creados, #{@updated} actualizados.", status: :see_other
    rescue ActiveRecord::RecordInvalid, InventoryAdjuster::InvalidAdjustment
      redirect_to new_seller_import_path, alert: "No se importó ningún producto. Revisá los datos.", status: :see_other
    rescue CSV::MalformedCSVError
      redirect_to new_seller_import_path, alert: "El CSV está dañado o tiene columnas inválidas.", status: :see_other
    rescue InvalidImport => e
      redirect_to new_seller_import_path, alert: e.message, status: :see_other
    end

    private

    class InvalidImport < StandardError; end

    def seller_only!
      head :forbidden unless current_user.seller?
    end

    def prepare_row(row, line)
      fields = row.transform_keys { |key| key.to_s.strip.downcase }
      errors = []
      sku = fields["codigo"].to_s.strip
      name = fields["nombre"].to_s.strip
      cat_name = fields["categoria"].to_s.strip
      category = Category.visible.where("LOWER(name) = ?", cat_name.downcase).first
      price = Integer(fields["precio_gs"], exception: false)
      stock = Integer(fields["stock"], exception: false)
      errors << "Falta el código (único por comercio)." if sku.blank?
      errors << "Falta el nombre." if name.blank?
      errors << "Categoría no encontrada." unless category
      errors << "Precio inválido." unless price && price >= 0
      errors << "Stock inválido." unless stock && stock >= 0
      variant = ProductVariant.where(store_id: @store.id, sku: sku).order(:id).first if sku.present?
      {line: line, sku: sku, name: name, category: category, price: price, stock: stock,
       description: fields["descripcion"].to_s, published: fields["publicado"].to_s.strip.downcase.in?(%w[si sí 1 true publicado]),
       variant: variant, product: variant&.product, errors: errors}
    end
  end
end
