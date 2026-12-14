class HealthController < ApplicationController
  CORE_TABLES = %w[users stores categories products product_variants orders].freeze
  CATALOG_COLUMNS = {
    "categories" => %w[active position parent_id],
    "products" => %w[active category_id store_id],
    "stores" => %w[status],
    "product_variants" => %w[stock price_pyg]
  }.freeze

  def show
    connection = ActiveRecord::Base.connection
    missing_core = CORE_TABLES.reject { |table| connection.data_source_exists?(table) }
    pending_catalog = CATALOG_COLUMNS.filter_map do |table, columns|
      next if missing_core.include?(table)
      table if columns.any? { |column| !connection.column_exists?(table, column) }
    end
    pending_cms = CmsSchema.pending_tables
    # Read-only database identity proof, without disclosing hostnames or credentials.
    database_fingerprint = connection.select_value(<<~SQL)
      SELECT md5(string_agg(c.oid::text || ':' || c.relfilenode::text, ',' ORDER BY c.relname, c.oid))
      FROM pg_class c
      JOIN pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'market' AND c.relkind IN ('r','p')
    SQL
    metadata = {
      release_marker: "p0-disabled-storage-adapter",
      database_fingerprint: database_fingerprint,
      deployment_sha: ENV["VERCEL_GIT_COMMIT_SHA"].to_s.first(12).presence,
      storage_configured: Rails.configuration.active_storage.service == :remote,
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
