# Explicit unavailable-storage adapter for serverless production without S3 credentials.
# Never writes to local/temporary disk. All mutations fail clearly rather than silently
# losing files between Vercel deployments.
require "active_storage/service"

module ActiveStorage
  class Service::DisabledService < Service
    class StorageUnavailable < StandardError; end

    def upload(*) = unavailable!
    def download(*) = unavailable!
    def download_chunk(*) = unavailable!
    def delete(*) = unavailable!
    def delete_prefixed(*) = unavailable!
    def url(*) = unavailable!
    def url_for_direct_upload(*) = unavailable!
    def headers_for_direct_upload(*) = unavailable!
    def exist?(*) = false

    private

    def unavailable!
      raise StorageUnavailable, "El almacenamiento persistente no está configurado. No se almacenó ningún archivo."
    end
  end
end
