# frozen_string_literal: true

# Catálogo exclusivamente visual, sin registros en PostgreSQL ni IDs de compra.
# Se utiliza solamente en una ruta protegida para superadministración.
class PreviewCatalog
  CATEGORIES = [
    ["Tecnología", "Dispositivos", "photo-1498049794561-7780e7231661"],
    ["Electrodomésticos", "Equipamiento para tu casa", "photo-1571175443880-49e1d25b2bc5"],
    ["Supermercado", "La compra de cada día", "photo-1542838132-92c53300491e"],
    ["Hogar y muebles", "Espacios para vivir", "photo-1555041469-a586c61ea9bc"],
    ["Moda", "Tu estilo", "photo-1483985988355-763728e1935b"],
    ["Belleza", "Cuidado personal", "photo-1596462502278-27bfdc403348"],
    ["Gastronomía", "Sabores y comidas", "photo-1504674900247-0877df9cc836"],
    ["Ferretería", "Todo para tus proyectos", "photo-1504148455328-c376907d081c"],
    ["Mascotas", "Para tus compañeros", "photo-1583337130417-3346a1be7dee"],
    ["Deportes", "Entrená con ganas", "photo-1517836357463-d25dfeac3438"],
    ["Librería", "Ideas y estudios", "photo-1497633762265-9d179a990aa6"],
    ["Automotor", "Tu vehículo", "photo-1486496572940-2bb2341fdbdf"]
  ].freeze

  DEMO_SUBCATEGORIES = {
    "Supermercado" => ["Despensa", "Carnes", "Frutas y verduras", "Bebidas", "Lácteos", "Congelados"],
    "Tecnología" => ["Celulares", "Informática", "Audio", "Accesorios", "Televisores"],
    "Electrodomésticos" => ["Heladeras", "Lavarropas", "Cocinas", "Climatización", "Pequeños electrodomésticos"],
    "Hogar y muebles" => ["Dormitorio", "Sala", "Cocina", "Decoración", "Jardín"],
    "Moda" => ["Mujer", "Hombre", "Niños", "Calzados", "Accesorios"],
    "Gastronomía" => ["Comidas", "Bebidas", "Restaurantes"],
    "Belleza" => ["Cuidado facial", "Cabello", "Higiene"],
    "Ferretería" => ["Herramientas", "Construcción", "Electricidad"],
    "Mascotas" => ["Alimentos", "Accesorios", "Cuidado"],
    "Deportes" => ["Fútbol", "Fitness", "Aire libre"],
    "Librería" => ["Cuadernos", "Útiles", "Libros"],
    "Automotor" => ["Accesorios", "Limpieza", "Herramientas"]
  }.freeze

  def self.subcategories(category)
    DEMO_SUBCATEGORIES.fetch(category, [])
  end

  # Used only for browsing fictional examples. Never queries real inventory.
  SUBCATEGORY_KEYWORDS = {
    "Celulares" => %w[smartphone], "Informática" => %w[teclado mouse],
    "Audio" => %w[auriculares parlante], "Accesorios" => %w[cargador correa soporte],
    "Pequeños electrodomésticos" => %w[licuadora cafetera freidora horno],
    "Climatización" => %w[ventilador], "Dormitorio" => %w[sábanas almohada],
    "Sala" => %w[mesa], "Cocina" => %w[organizador], "Mujer" => %w[camisa remera],
    "Hombre" => %w[jeans camisa], "Calzados" => %w[zapatillas],
    "Despensa" => %w[arroz yerba azúcar aceite], "Lácteos" => %w[leche],
    "Comidas" => %w[hamburguesa pizza empanadas sándwich],
    "Cabello" => %w[shampoo secador], "Cuidado facial" => %w[crema solar],
    "Herramientas" => %w[taladro destornilladores herramientas],
    "Alimentos" => %w[alimento perros], "Fútbol" => %w[pelota],
    "Fitness" => %w[mancuernas colchoneta], "Cuadernos" => %w[cuaderno agenda],
    "Útiles" => %w[bolígrafos resaltadores]
  }.freeze

  def self.filter_subcategory(products, name)
    tokens = SUBCATEGORY_KEYWORDS[name.to_s]
    return nil unless tokens
    matched = products.select { |item| tokens.any? { |term| item[:name].downcase.include?(term) } }
    matched.presence
  end

  # Individually matched, free-to-use Unsplash product photography.
  # No paid Unsplash+ assets. Keep sources for licensing verification.
  PRODUCT_PHOTOS = {
    0 => ["photo-1739764575613-ecc078ed173d", "https://unsplash.com/photos/x0wRdYOUxB8"],
    1 => ["photo-1724997816595-c235dc27c2ef", "https://unsplash.com/photos/6WTXdiNAuZM"],
    2 => ["photo-1790013339698-d2f999a638eb", "https://unsplash.com/photos/TGlwUoFhkik"],
    3 => ["photo-1768511565468-7d868e91fdca", "https://unsplash.com/photos/g3D1s6FQYfU"],
    4 => ["photo-1773147030665-8653046b99ab", "https://unsplash.com/photos/yUu1bgbTJ00"],
    5 => ["photo-1667011140255-de6f52e4823a", "https://unsplash.com/photos/-AXMFJlYc88"],
    7 => ["photo-1624666343635-79c8d045408c", "https://unsplash.com/photos/PhSpgrpSzoY"],
    8 => ["photo-1704428381387-3b457403131d", "https://unsplash.com/photos/MSsr73R8it8"],
    9 => ["photo-1633450083431-a111627f6df2", "https://unsplash.com/photos/p67id_rMTBU"]
  }.freeze

  STORES = [
    ["Nexo Digital", 0, "#173F5F", "Tecnología"],
    ["Casa Nova", 3, "#9A6734", "Hogar y decoración"],
    ["Electro Uno", 1, "#355D78", "Electrodomésticos"],
    ["Mercado Central", 2, "#276749", "Almacén y supermercado"],
    ["Estilo Urbano", 4, "#653C72", "Moda y accesorios"],
    ["Bella Vida", 5, "#B95A7C", "Belleza y cuidado"],
    ["Buen Sabor", 6, "#AD4F23", "Gastronomía"],
    ["Herramax", 7, "#505C39", "Ferretería"],
    ["Mundo Animal", 8, "#2B776F", "Mascotas"],
    ["Punto Sport", 9, "#2659A3", "Deportes"],
    ["Papel y Letras", 10, "#785A36", "Librería"],
    ["Motor Plus", 11, "#444C5B", "Automotor"]
  ].freeze

  # Cinco artículos de cada rubro: 60 referencias para revisión comercial.
  PRODUCTS = [
    ["Auriculares inalámbricos Bluetooth", 159000, 0, 0],
    ["Smartphone 128 GB pantalla 6,6 pulgadas", 1099000, 0, 0],
    ["Parlante portátil recargable", 289000, 0, 0],
    ["Teclado y mouse inalámbricos", 129000, 0, 0],
    ["Cargador USB-C de 30 W", 89000, 0, 0],
    ["Licuadora de vidrio 1,5 L", 269000, 2, 1],
    ["Freidora de aire digital 5 L", 549000, 2, 1],
    ["Ventilador de pie 18 pulgadas", 349000, 2, 1],
    ["Horno eléctrico 42 L", 639000, 2, 1],
    ["Cafetera eléctrica 12 tazas", 249000, 2, 1],
    ["Arroz blanco 5 kg", 39500, 3, 2],
    ["Aceite vegetal 900 ml", 17500, 3, 2],
    ["Leche entera 1 L", 8500, 3, 2],
    ["Yerba mate tradicional 1 kg", 20500, 3, 2],
    ["Azúcar blanca 2 kg", 15500, 3, 2],
    ["Juego de sábanas dos plazas", 149000, 1, 3],
    ["Mesa auxiliar de madera", 279000, 1, 3],
    ["Lámpara de escritorio LED", 115000, 1, 3],
    ["Almohada de fibra suave", 79000, 1, 3],
    ["Organizador modular de hogar", 139000, 1, 3],
    ["Remera de algodón unisex", 79000, 4, 4],
    ["Pantalón jeans clásico", 189000, 4, 4],
    ["Zapatillas urbanas", 259000, 4, 4],
    ["Mochila casual de lona", 159000, 4, 4],
    ["Camisa manga corta", 129000, 4, 4],
    ["Kit de cuidado facial", 169000, 5, 5],
    ["Shampoo nutritivo 400 ml", 49000, 5, 5],
    ["Crema hidratante corporal", 69000, 5, 5],
    ["Secador de cabello compacto", 179000, 5, 5],
    ["Protector solar FPS 50", 99000, 5, 5],
    ["Hamburguesa completa", 34000, 6, 6],
    ["Pizza muzzarella grande", 79000, 6, 6],
    ["Empanadas surtidas docena", 52000, 6, 6],
    ["Menú ejecutivo con bebida", 45000, 6, 6],
    ["Sándwich de pollo", 29000, 6, 6],
    ["Taladro eléctrico 650 W", 329000, 7, 7],
    ["Caja de herramientas 40 piezas", 199000, 7, 7],
    ["Juego de destornilladores", 89000, 7, 7],
    ["Cinta métrica 5 m", 35000, 7, 7],
    ["Guantes de trabajo reforzados", 29000, 7, 7],
    ["Alimento para perros 3 kg", 89000, 8, 8],
    ["Cama acolchada para mascotas", 129000, 8, 8],
    ["Correa y collar ajustables", 55000, 8, 8],
    ["Juguete mordedor resistente", 39000, 8, 8],
    ["Comedero doble antideslizante", 49000, 8, 8],
    ["Pelota de fútbol tamaño 5", 119000, 9, 9],
    ["Mancuernas de 2 kg par", 89000, 9, 9],
    ["Colchoneta de entrenamiento", 99000, 9, 9],
    ["Botella deportiva 750 ml", 45000, 9, 9],
    ["Cuerda para saltar ajustable", 39000, 9, 9],
    ["Cuaderno universitario 100 hojas", 22000, 10, 10],
    ["Set de bolígrafos x12", 28000, 10, 10],
    ["Agenda semanal tapa dura", 69000, 10, 10],
    ["Resaltadores de colores x6", 34000, 10, 10],
    ["Mochila escolar reforzada", 149000, 10, 10],
    ["Kit de limpieza para automóvil", 119000, 11, 11],
    ["Soporte de celular para auto", 59000, 11, 11],
    ["Compresor de aire portátil 12 V", 219000, 11, 11],
    ["Alfombrillas universales juego", 169000, 11, 11],
    ["Organizador para baúl", 99000, 11, 11]
  ].freeze

  def self.image(photo_id, width: 500, square: false)
    shape = square ? "&h=#{width}&fit=pad&bg=ffffff" : "&fit=crop"
    "https://images.unsplash.com/#{photo_id}?fm=webp&w=#{width}&q=76#{shape}"
  end

  def self.stores
    STORES.each_with_index.map do |(name, category, color, sector), id|
      { id: id + 1, name: name, category_id: category, color: color, sector: sector,
        location: "Limpio, Paraguay", initials: name.split.map { |s| s[0] }.join.first(3),
        image: image(CATEGORIES[category][2], width: 900) }
    end
  end

  def self.products
    PRODUCTS.each_with_index.map do |(name, price, store_idx, category_idx), index|
      { id: index + 1, name: name, price: price, old_price: (index % 6).zero? ? (price * 1.18).round(-3) : nil,
        store: STORES[store_idx][0], category: CATEGORIES[category_idx][0],
        image: image(PRODUCT_PHOTOS.dig(index, 0) || CATEGORIES[category_idx][2], square: true), category_id: category_idx, store_id: store_idx + 1,
        label: (index % 6).zero? ? "Precio especial" : (index % 5).zero? ? "Nuevo" : nil }
    end
  end
end
