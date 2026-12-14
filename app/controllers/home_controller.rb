class HomeController < ApplicationController
  before_action :authenticate_user!, only: [:confirm, :commercial_preview]
  before_action :require_commercial_preview_admin!, only: :commercial_preview
  before_action :load_commercial_mode
  before_action :block_preopening_transactions, only: [:change, :confirm, :favorite]
  before_action :prepare_market, except: [:suggest, :change, :favorite, :confirm]
  before_action :basket, except: :suggest

  def index
    response.headers["Cache-Control"] = "private, no-store, max-age=0"
    if params[:q].present? || params[:category].present?
      return catalog if @preopening
      catalog
      return render :catalog
    end
    prepare_commercial_home
    if @preopening
      @preview_products = PreviewCatalog.products
      @preview_stores = PreviewCatalog.stores
    end
  end

  def commercial_preview
    response.headers["Cache-Control"] = "private, no-store, max-age=0"
    response.headers["X-Robots-Tag"] = "noindex, nofollow, noarchive"
    prepare_commercial_home
    @title = "Vista comercial"
    @preview_stores = PreviewCatalog.stores
    @preview_products = PreviewCatalog.products
    @preview_categories = Category.visible.order(*(Category.column_names.include?("position") ? [:position, :name] : [:name])).pluck(:name)
    @preview_sections = CmsSchema.available?(:home_sections) ? HomeSection.live.to_a : []
    @preview_banners = CmsSchema.available?(:marketplace_banners) ? MarketplaceBanner.visible.ordered.where(placement: %w[home_carousel home_secondary campaign]).limit(8).to_a : []
    render :commercial_preview
  end

  def catalog
    return render_preopening_catalog if @preopening
    @shop = Store.approved.find(params[:id]) if params[:id]
    @category = Category.visible.find_by(id: params[:category])
    @title = @shop&.name || @category&.name || (params[:q].present? ? "Resultados de búsqueda" : "Catálogo")
    @items = @products
    @items = @items.where(store_id: @shop&.id || params[:store]) if @shop || params[:store].present?
    if params[:category].present?
      ids = [@category&.id].compact
      if Category.column_names.include?("parent_id")
        loop do
          more = Category.visible.where(parent_id: ids).pluck(:id) - ids
          break if more.empty?
          ids.concat(more)
        end
      end
      @items = @items.where(category_id: ids)
    end
    @items = search(@items) if params[:q].present?
    @brands = ProductVariant.where(product_id: @items.select(:id)).distinct.pluck(Arel.sql("options->>'brand'")).compact_blank.sort
    variants = ProductVariant.all
    variants = variants.where("options->>'brand' = ?", params[:brand]) if params[:brand].present?
    if params[:q].present? && params[:sort].blank?
      @items = @items.order(Arel.sql(Product.sanitize_sql_array(["CASE WHEN products.name ILIKE ? THEN 0 ELSE 1 END", pattern])))
    end
    variants = variants.where("stock > 0") if params[:stock] == "1"
    variants = variants.where("price_pyg >= ?", params[:min].to_s.to_i) if params[:min].present?
    variants = variants.where("price_pyg <= ?", params[:max].to_s.to_i) if params[:max].present?
    @items = @items.joins("JOIN (#{variants.select('product_id, min(price_pyg) AS starting_price').group(:product_id).to_sql}) prices ON prices.product_id = products.id")
    @items = @items.order(Arel.sql("prices.starting_price #{params[:sort] == 'asc' ? 'ASC' : 'DESC'}")) if %w[asc desc].include?(params[:sort])
    @page = params[:page].to_s.to_i.clamp(1, 10000)
    @items = @items.order(id: :desc).offset((@page - 1) * 20).limit(21).to_a
    @promos = []
    if (@shop || @category) && CmsSchema.available?(:marketplace_banners)
      filter = @shop ? {placement: "store", store_id: @shop.id} : {placement: "category", category_id: @category.id}
      @promos = MarketplaceBanner.visible.ordered.where(filter).limit(6)
    end
  end

  def stores
    if @preopening
      @demo_stores = PreviewCatalog.stores
      @demo_stores = @demo_stores.select { |store| store[:name].downcase.include?(params[:q].to_s.strip.downcase) } if params[:q].present?
      @title = "Comercios de Limpio · Demostración"
      return render :preopening_stores
    end
    @title = "Comercios de Limpio"
    @stores = @stores.where("name ILIKE ?", pattern) if params[:q].present?
  end

  def product
    if @preopening
      match = params[:id].to_s.match(/\Ademo-(\d+)\z/)
      @demo_product = match && PreviewCatalog.products.find { |item| item[:id] == match[1].to_i }
      raise ActiveRecord::RecordNotFound unless @demo_product
      @title = @demo_product[:name]
      @demo_related = PreviewCatalog.products.select { |item| item[:category_id] == @demo_product[:category_id] && item[:id] != @demo_product[:id] }.first(5)
      return render :preopening_product
    end
    @product = @products.find(params[:id])
    @title = @product.name
    @variants = @product.product_variants.sort_by { |v| [v.stock.zero? ? 1 : 0, v.price_pyg, v.id] }
    @variant = @variants.find { |v| v.id.to_s == params[:variant] } || @variants.first
    @related = @products.where.not(id: @product.id)
  end

  def suggest
    return render json: [] if params[:q].blank?
    if @preopening
      query = params[:q].to_s.strip.downcase.first(100)
      results = PreviewCatalog.products.select { |p| p[:name].downcase.include?(query) }.first(5).map { |p| [p[:name], product_path("demo-#{p[:id]}")] }
      results += PreviewCatalog.stores.select { |s| s[:name].downcase.include?(query) }.first(3).map { |s| ["Comercio · #{s[:name]}", shop_path("demo-#{s[:id]}")] }
      results += PreviewCatalog::CATEGORIES.each_with_index.filter_map { |(name, _desc, _photo), index| ["Categoría · #{name}", catalog_path(category: index)] if name.downcase.include?(query) }.first(3)
      return render json: results
    end
    data = search(listed).limit(5).map { |p| [p.name, product_path(p)] }
    data += Category.visible.where("name ILIKE ?", pattern).limit(3).map { |c| ["Categoría · #{c.name}", catalog_path(category: c.id)] }
    data += Store.approved.where("name ILIKE ?", pattern).limit(3).map { |s| ["Comercio · #{s.name}", shop_path(s)] }
    render json: data
  end

  def favorites
    if @preopening
      @title = "Favoritos disponibles en el lanzamiento"
      return render :preopening_cart
    end
    @title = "Favoritos"
    @items = @products.where(id: @saved)
  end

  def favorite
    id = listed.find(params[:id]).id
    session[:saved] = @saved.include?(id) ? @saved - [id] : (@saved + [id]).first(40)
    flash[:alert] = "Podés guardar hasta 40 productos." if !@saved.include?(id) && @saved.size >= 40
    redirect_back_or_to favorites_path, status: :see_other
  end

  def cart
    if @preopening
      @title = "Carrito deshabilitado durante la preapertura"
      return render :preopening_cart
    end
    @title = "Carrito"
    @lines = ProductVariant.includes(product: :store).where(id: @bag.keys, product_id: listed.select(:id))
  end

  def change
    key = params[:variant].to_s
    if params[:remove]
      @bag.delete(key)
    else
      item = ProductVariant.where(product_id: listed.select(:id)).find(key)
      quantity = Integer(params[:quantity], exception: false).to_i
      quantity += @bag.fetch(key, 0) unless params[:replace]
      unless quantity.between?(1, [item.stock, 999].min) && (@bag.key?(key) || @bag.size < 25) && item.id.to_s == key
        return redirect_back_or_to cart_path, alert: "Revisá el stock y el límite de 25 artículos distintos.", status: :see_other
      end
      @bag[key] = quantity
    end
    session[:bag] = @bag
    redirect_to cart_path, status: :see_other
  end

  def confirm
    return head :forbidden unless current_user.customer?
    items = @bag.map { |id, qty| {variant_id: id, quantity: qty, expected_price: params.fetch(:prices, {})[id].to_s} }
    order = CheckoutCreator.call(user: current_user, items: items)
    session.delete(:bag)
    redirect_to cart_path, notice: "Pedido registrado · Compra Nº #{order.id}", status: :see_other
  rescue CheckoutCreator::InvalidPurchase, ActiveRecord::RecordNotFound
    redirect_to cart_path, alert: "Cambió la disponibilidad o el precio. Revisá tu carrito.", status: :see_other
  end

  private

  def load_commercial_mode
    @preopening = PreopeningMode.enabled?
    if @preopening
      response.headers["Cache-Control"] = "private, no-store, max-age=0"
      response.headers["X-Robots-Tag"] = "noindex, nofollow, noarchive"
    end
  end

  def block_preopening_transactions
    head :forbidden if @preopening
  end

  def render_preopening_catalog
    @demo_stores = PreviewCatalog.stores
    @demo_categories = PreviewCatalog::CATEGORIES
    if params[:id].present?
      match = params[:id].to_s.match(/\Ademo-(\d+)\z/)
      @demo_shop = match && @demo_stores.find { |shop| shop[:id] == match[1].to_i }
      raise ActiveRecord::RecordNotFound unless @demo_shop
    end
    @title = @demo_shop&.dig(:name) || "Catálogo · Demostración"
    products = PreviewCatalog.products
    products = products.select { |p| p[:store_id] == @demo_shop[:id] } if @demo_shop
    if params[:store].present? && !@demo_shop
      products = products.select { |p| p[:store_id] == params[:store].to_i }
    end
    if params[:category].present?
      products = products.select { |p| p[:category_id] == params[:category].to_i && params[:category].to_s.match?(/\A\d+\z/) }
    end
    if params[:q].present?
      q = params[:q].to_s.downcase.strip.first(100)
      products = products.select { |p| [p[:name], p[:store], p[:category]].any? { |text| text.downcase.include?(q) } }
    end
    if params[:sub].present? && params[:category].present?
      subsection = params[:sub].to_s.first(70)
      category = PreviewCatalog::CATEGORIES[params[:category].to_i]
      if category && PreviewCatalog.subcategories(category.first).include?(subsection)
        matches = PreviewCatalog.filter_subcategory(products, subsection)
        if matches
          products = matches
        else
          @demo_category_notice = "Todavía no hay artículos específicos de #{subsection} en la demostración. Se muestran otros ejemplos del rubro."
        end
      end
    end
    products = products.select { |p| p[:price] >= params[:min].to_i } if params[:min].present?
    products = products.select { |p| p[:price] <= params[:max].to_i } if params[:max].present?
    products = case params[:sort]
      when "asc" then products.sort_by { |p| [p[:price], p[:id]] }
      when "desc" then products.sort_by { |p| [-p[:price], p[:id]] }
      when "new" then products.reverse
      else products
    end
    @page = params[:page].to_i.clamp(1, 1000)
    @demo_total = products.size
    @demo_items = products.slice((@page - 1) * 20, 20) || []
    render :preopening_catalog
  end

  def prepare_commercial_home
    @hero_content = MarketplaceContent.hero if CmsSchema.available?(:marketplace_contents)
    @sections = CmsSchema.available?(:home_sections) ? HomeSection.live.to_a : []
    @banners = CmsSchema.available?(:marketplace_banners) ? MarketplaceBanner.visible.ordered.with_attached_desktop_image.with_attached_mobile_image : MarketplaceBanner.none
    @has_products = listed.exists?
    @kinds = @sections.map(&:kind)
  end

  def require_commercial_preview_admin!
    head :forbidden unless current_user&.super_admin?
  end

  def listed
    Product.where(active: true, store_id: Store.approved.select(:id), category_id: Category.visible.select(:id),
      id: ProductVariant.select(:product_id))
  end

  def prepare_market
    @media = StorageReadiness.available?
    @products = listed.preload(:store, :category, :product_variants)
    @products = @products.with_attached_images if @media
    @stores = Store.approved.order(:name)
    @stores = @stores.with_attached_logo if @media
    @categories = Category.visible.order(*(Category.column_names.include?("position") ? [:position, :name] : [:name]))
    @footer_pages = CmsSchema.available?(:content_pages) ? ContentPage.live.order(:title).limit(12) : []
    @announcement_content = MarketplaceContent.find_by(key: "home_announcement", active: true) if CmsSchema.available?(:marketplace_contents)
  end

  def basket
    @saved = session[:saved] || []
    @bag = session[:bag] || {}
  end

  def pattern
    "%#{Product.sanitize_sql_like(params[:q].to_s.strip.first(100))}%"
  end

  def search(scope)
    scope.joins(:store, :category).where("products.name ILIKE :q OR stores.name ILIKE :q OR categories.name ILIKE :q", q: pattern)
  end
end
