require_relative "../vercel_database"
VercelDatabase.configure(ENV)

Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = false
  config.public_file_server.enabled = true
  config.assume_ssl = true
  config.force_ssl = true
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")
  config.logger = ActiveSupport::Logger.new($stdout)
  remote_storage_ready = %w[S3_ENDPOINT S3_BUCKET S3_ACCESS_KEY_ID S3_SECRET_ACCESS_KEY].all? { |key| ENV[key].present? }
  limited_storage = ENV["MARKET_STORAGE_PUBLIC_KEY"].present? && ENV["MARKET_STORAGE_URL"].present?
  config.active_storage.service = limited_storage ? :market : (remote_storage_ready ? :remote : :disabled)
  config.active_storage.draw_routes = limited_storage || remote_storage_ready
  if limited_storage
    config.active_storage.resolve_model_to_route = :rails_storage_proxy
    config.active_storage.urls_expire_in = 1.hour
    config.active_job.queue_adapter = :inline if ENV["REDIS_URL"].blank?
  end
  ENV["AWS_EC2_METADATA_DISABLED"] = "true"
  config.action_mailer.default_url_options = { host: ENV.fetch("APP_HOST", "limpiomarket.vercel.app"), protocol: "https" }
end
