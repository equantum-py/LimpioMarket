xml.instruct!
xml.urlset(xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9") do
  xml.url do
    xml.loc root_url
  end
  [catalog_url, shops_url].each { |url| xml.url { xml.loc url } }
  Store.approved.find_each { |store| xml.url { xml.loc shop_url(store) } }
  Product.where(active: true, category_id: Category.visible.select(:id), store_id: Store.approved.select(:id), id: ProductVariant.select(:product_id)).find_each { |product| xml.url { xml.loc product_url(product) } }
  @pages.each do |page|
    xml.url do
      xml.loc public_page_url(slug: page.slug)
      xml.lastmod page.updated_at.utc.iso8601
    end
  end
end
