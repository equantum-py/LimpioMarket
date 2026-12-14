# Protect Devise forms and connection details in request logs.
Rails.application.config.filter_parameters += %i[
  passw email secret token api_key access_key database_url authorization
  credential encrypted_password otp session cookie
]
