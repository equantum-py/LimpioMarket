Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = false
  config.public_file_server.enabled = true
  config.assume_ssl = true
  config.force_ssl = true
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")
  config.logger = ActiveSupport::Logger.new($stdout)
  # Temporary storage for deployment validation only; not durable on Vercel.
  remote_storage_ready = %w[S3_ENDPOINT S3_BUCKET S3_ACCESS_KEY_ID S3_SECRET_ACCESS_KEY].all? { |key| ENV[key].present? }
  config.active_storage.service = remote_storage_ready ? :remote : :test
  ENV["AWS_EC2_METADATA_DISABLED"] = "true" if ENV["AWS_EC2_METADATA_DISABLED"].blank?
  config.action_mailer.default_url_options = { host: ENV.fetch("APP_HOST", "localhost"), protocol: "https" }
end
