Rails.application.configure do
  config.eager_load = false
  config.secret_key_base = "test-only-" * 16
  config.active_storage.service = :test
  config.active_job.queue_adapter = :test
  config.action_controller.allow_forgery_protection = false
  config.action_mailer.default_url_options = { host: "example.test" }
end
