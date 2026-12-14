require "active_storage/service"
require "net/http"
require "digest"

# The public API key alone grants nothing. Storage RLS checks a short-lived
# capability for one object and operation, never returned to the browser.
class ActiveStorage::Service::MarketService < ActiveStorage::Service
  HOST = "tiqvcxasaqboxyydwzhz.supabase.co"
  BUCKET = "limpiomarket-media"
  class Grant < ActiveRecord::Base
    self.table_name = "entries"
  end
  class Unavailable < StandardError; end

  def upload(key, io, checksum: nil, content_type: nil, **)
    data = io.read(5.megabytes + 1)
    raise ActiveStorage::IntegrityError if !data || data.bytesize > 5.megabytes
    raise ActiveStorage::IntegrityError unless MediaUploadSafety::ALLOWED.key?(content_type) &&
      Marcel::MimeType.for(StringIO.new(data)) == content_type
    raise ActiveStorage::IntegrityError if checksum && Digest::MD5.base64digest(data) != checksum
    transmit(key, "insert", Net::HTTP::Post, data, {"Content-Type" => content_type})
  end

  def download(key, &block)
    bytes = transmit(key, "read", Net::HTTP::Get)
    block ? block.call(bytes) : bytes
  end

  def download_chunk(key, range)
    download(key).byteslice(range)
  end

  def delete(key)
    transmit(key, "delete", Net::HTTP::Delete)
  rescue ActiveStorage::FileNotFoundError
    nil
  end

  # This service never generates variants under a prefix.
  def delete_prefixed(prefix)
    raise ArgumentError unless prefix.start_with?("variants/")
  end

  def exist?(key)
    transmit(key, "read", Net::HTTP::Head)
    true
  rescue ActiveStorage::FileNotFoundError
    false
  end

  private

  def transmit(key, verb, method, body = nil, headers = {})
    raise Unavailable if Grant.connection.transaction_open?
    path = "market/site/incoming/#{Digest::SHA256.hexdigest(key).first(48)}"
    token = SecureRandom.hex(32)
    ticket = Grant.create!(kind: "storage_grant", name: Digest::SHA256.hexdigest(token),
      ends_at: 60.seconds.from_now, details: {path: path, verb: verb})
    route = verb == "read" ? "authenticated/" : ""
    uri = URI::HTTPS.build(host: HOST, path: "/storage/v1/object/#{route}#{BUCKET}/#{path}")
    public_key = ENV.fetch("MARKET_STORAGE_PUBLIC_KEY")
    headers["Authorization"] = "Bearer #{public_key}" if public_key.start_with?("eyJ")
    request = method.new(uri, headers.merge("apikey" => public_key, "x-lm-ticket" => token))
    request.body = body if body
    response = Net::HTTP.start(HOST, 443, use_ssl: true, open_timeout: 4, read_timeout: 15) { |http| http.request(request) }
    return response.body if response.is_a?(Net::HTTPSuccess)
    raise ActiveStorage::FileNotFoundError if response.code == "404"
    raise Unavailable, "Storage #{verb} HTTP #{response.code}"
  rescue Timeout::Error, SocketError, IOError, SystemCallError
    raise Unavailable
  ensure
    ticket&.delete
  end
end
