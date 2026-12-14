# One request-scoped inventory instead of a network round trip for each column.
class MarketSchema < ActiveSupport::CurrentAttributes
  attribute :inventory

  def self.columns(table)
    self.inventory ||= ActiveRecord::Base.connection.select_rows(<<~SQL).group_by(&:first).transform_values { |rows| rows.map(&:last) }
      SELECT c.relname, a.attname
      FROM pg_catalog.pg_class c
      JOIN pg_catalog.pg_attribute a ON a.attrelid = c.oid
      WHERE c.relnamespace = current_schema()::regnamespace AND c.relkind IN ('r','p')
        AND a.attnum > 0 AND NOT a.attisdropped
    SQL
    inventory.fetch(table.to_s, [])
  end
end
