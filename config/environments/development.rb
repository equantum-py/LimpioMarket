Rails.application.configure do
  config.eager_load = false
  config.active_storage.service = :local
  config.action_mailer.default_url_options = { host: "localhost", port: 3000 }
end
