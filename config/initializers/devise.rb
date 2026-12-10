Devise.setup do |config|
  config.mailer_sender = "no-reply@example.invalid"
  require "devise/orm/active_record"
end
