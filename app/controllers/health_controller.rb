class HealthController < ApplicationController
  CORE_TABLES = %w[users stores categories products product_variants orders].freeze

  def show
    connection = ActiveRecord::Base.connection
    missing_core = CORE_TABLES.reject { |table| connection.data_source_exists?(table) }
    pending_cms = CmsSchema.pending_tables
    if missing_core.any?
      render json: { status: "unavailable", component: "database_schema" },
        status: :service_unavailable
    else
      render json: { status: pending_cms.empty? ? "ok" : "degraded",
        cms_migrations_pending: pending_cms }, status: :ok
    end
  end
end
