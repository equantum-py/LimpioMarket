require_relative "boot"
require "rails/all"
Bundler.require(*Rails.groups)
# Active Storage resolves custom service adapters via require, not Zeitwerk.
$LOAD_PATH.unshift(Rails.root.join("lib").to_s) unless $LOAD_PATH.include?(Rails.root.join("lib").to_s)
module LimpioMarket
  class Application < Rails::Application
    config.load_defaults 8.1
    config.time_zone = "America/Asuncion"
    config.active_job.queue_adapter = :sidekiq
  end
end
