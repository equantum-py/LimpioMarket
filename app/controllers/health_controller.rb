class HealthController < ApplicationController
  CORE_TABLES = %w[users stores categories products product_variants orders].freeze
  CATALOG_COLUMNS = {
    "categories" => %w[active position parent_id],
    "products" => %w[active category_id store_id],
    "stores" => %w[status],
    "product_variants" => %w[stock price_pyg]
  }.freeze

  def show
    missing_core = CORE_TABLES.reject { |table| MarketSchema.columns(table).any? }
    pending_catalog = CATALOG_COLUMNS.filter_map do |table, columns|
      next if missing_core.include?(table)
      table if (columns - MarketSchema.columns(table)).any?
    end
    pending_cms = CmsSchema.pending_tables
    metadata = {
      release_marker: "p0-disabled-storage-adapter",
      deployment_sha: ENV["VERCEL_GIT_COMMIT_SHA"].to_s.first(12).presence,
      transaction_pool: ActiveRecord::Base.connection_db_config.configuration_hash[:port].to_i == 6543,
      storage_configured: Rails.configuration.active_storage.service.in?([:remote, :market]),
      media_schema_ready: StorageReadiness.available?
    }

    if missing_core.any? || pending_catalog.any?
      render json: metadata.merge(status: "unavailable", component: "database_schema",
        catalog_migrations_pending: (missing_core + pending_catalog).uniq), status: :service_unavailable
    else
      render json: metadata.merge(status: pending_cms.empty? ? "ok" : "degraded",
        cms_migrations_pending: pending_cms), status: :ok
    end
  end
end
