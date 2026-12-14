# Temporary deployment-compatibility boundary: legacy marketplace remains available while
# additive CMS migrations run. An unrelated SQL error is never rescued or hidden.
class CmsSchema
  REQUIRED = {
    marketplace_contents: %w[key active title],
    marketplace_banners: %w[placement position published starts_at ends_at],
    media_assets: %w[name checksum],
    home_sections: %w[kind published position item_limit selected_ids media_asset_id],
    content_pages: %w[slug published share_media_asset_id]
  }.freeze

  def self.available?(name)
    key = name.to_sym
    required = REQUIRED.fetch(key)
    conn = ActiveRecord::Base.connection
    table = key.to_s
    result = conn.data_source_exists?(table) &&
      required.all? { |column| conn.column_exists?(table, column) }
    Rails.logger.warn("LimpioMarket CMS schema pending: #{table}; run bin/rails db:migrate") unless result
    result
  end

  def self.pending_tables
    REQUIRED.keys.reject { |table| available?(table) }
  end
end
