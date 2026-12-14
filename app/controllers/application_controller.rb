class ApplicationController < ActionController::Base
  include Pundit::Authorization
  before_action :set_spanish_locale

  private

  def set_spanish_locale
    I18n.locale = :"es-PY"
  end

  public
  protect_from_forgery with: :exception
  if Rails.env.production?
    prepend_before_action :require_database_url
    rescue_from ActiveRecord::ConnectionNotEstablished, ActiveRecord::ConnectionTimeoutError, with: :database_unavailable
  end

  private

  def require_database_url
    database_unavailable if ENV["DATABASE_URL"].blank?
  end

  def database_unavailable(error = nil)
    reason = error ? [error.class.name, error.cause&.class&.name].compact.join(" / ") : "DATABASE_URL missing"
    Rails.logger.error("PostgreSQL unavailable: #{reason}")
    response.headers["Retry-After"] = "60"
    response.headers["Cache-Control"] = "no-store"
    render plain: "LimpioMarket está en mantenimiento. Volvé a intentar en unos minutos.", status: :service_unavailable
  end
end
