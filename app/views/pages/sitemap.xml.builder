xml.instruct!
xml.urlset(xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9") do
  xml.url do
    xml.loc root_url
  end
  @pages.each do |page|
    xml.url do
      xml.loc public_page_url(slug: page.slug)
      xml.lastmod page.updated_at.utc.iso8601
    end
  end
end
