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
  config.active_storage.service = remote_storage_ready ? :remote : :disabled
  config.active_storage.draw_routes = remote_storage_ready
  ENV["AWS_EC2_METADATA_DISABLED"] = "true"
  config.action_mailer.default_url_options = { host: ENV.fetch("APP_HOST", "limpiomarket.vercel.app"), protocol: "https" }
end
