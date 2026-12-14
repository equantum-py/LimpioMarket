# A service adapter alone is not proof that production has the attachment tables.
# Do not preload or render files until both the remote service and schema are ready.
class StorageReadiness
  def self.available?
    service = Rails.configuration.active_storage.service
    return false if service.nil? || service == :disabled

    connection = ActiveRecord::Base.connection
    %w[active_storage_blobs active_storage_attachments].all? { |table| connection.data_source_exists?(table) }
  end
end
