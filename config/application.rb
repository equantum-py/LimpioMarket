require_relative "boot"
require "rails/all"
Bundler.require(*Rails.groups)
module LimpioMarket
  class Application < Rails::Application
    config.load_defaults 8.1
    config.time_zone = "America/Asuncion"
    config.active_job.queue_adapter = :sidekiq
  end
end
