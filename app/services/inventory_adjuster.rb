class InventoryAdjuster
  class InvalidAdjustment < StandardError; end

  def self.call(variant:, user:, delta:, reason:, note: nil)
    raise InvalidAdjustment unless user&.seller? || user&.super_admin?
    unless user.super_admin? || (variant.store.approved? && user.store_memberships.exists?(store_id: variant.store_id))
      raise Pundit::NotAuthorizedError
    end
    raise InvalidAdjustment unless delta.to_s.match?(/\A-?[1-9][0-9]*\z/) && InventoryMovement::REASONS.include?(reason)
    raise InvalidAdjustment if note.to_s.length > 500

    ProductVariant.transaction do
      variant.lock!
      before = variant.stock
      after = before + delta.to_i
      raise InvalidAdjustment if after.negative?
      previous_scope = ActiveSupport::IsolatedExecutionState[:limpiomarket_inventory_change]
      begin
        ActiveSupport::IsolatedExecutionState[:limpiomarket_inventory_change] = variant.id
        variant.update!(stock: after)
      ensure
        ActiveSupport::IsolatedExecutionState[:limpiomarket_inventory_change] = previous_scope
      end
      InventoryMovement.create!(
        product_variant: variant, store: variant.store, user: user,
        delta: delta.to_i, stock_before: before, stock_after: after,
        reason: reason, note: note
      )
    end
  end
end
