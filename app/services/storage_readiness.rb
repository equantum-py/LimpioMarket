# A service adapter alone is not proof that production has the attachment tables.
# Do not preload or render files until both the remote service and schema are ready.
class StorageReadiness
  def self.available?
    service = Rails.configuration.active_storage.service
    return false if service.nil? || service == :disabled
    if service == :market
      return false if ENV["MARKET_STORAGE_PUBLIC_KEY"].blank? || ENV["MARKET_STORAGE_URL"].blank?
      # El adaptador limitado necesita permisos temporales persistentes en PostgreSQL.
      # Sin esta tabla no puede almacenar ni recuperar archivos de Supabase.
      return false unless %w[kind name ends_at details].all? { |column| MarketSchema.columns("entries").include?(column) }
    end

    %w[active_storage_blobs active_storage_attachments].all? { |table| MarketSchema.columns(table).any? }
  end
end
