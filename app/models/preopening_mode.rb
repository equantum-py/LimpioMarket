# frozen_string_literal: true
class PreopeningMode
  KEY = "preopening_mode"
  def self.enabled?
    return true unless CmsSchema.available?(:marketplace_contents)
    setting = MarketplaceContent.find_by(key: KEY)
    setting.nil? ? true : setting.active?
  end

  def self.change!(enabled:, actor:)
    raise ActiveRecord::RecordNotFound unless actor&.super_admin?
    raise "Falta la migración del historial de cambios" unless MarketplaceModeChange.table_exists?
    MarketplaceContent.transaction do
      setting = MarketplaceContent.find_or_initialize_by(key: KEY)
      previous = setting.persisted? ? setting.active_in_database : true
      setting.assign_attributes(title: "Modo preapertura", active: enabled, updated_by: actor)
      setting.save!
      MarketplaceModeChange.create!(enabled: enabled, previous_enabled: previous, user: actor)
    end
  end
end
