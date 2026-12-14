Devise.setup do |config|
  config.mailer_sender = "no-reply@example.invalid"
  config.responder.error_status = 422
  config.responder.redirect_status = 303
  require "devise/orm/active_record"
end
