# frozen_string_literal: true
class PreopeningMode
  KEY = "preopening_mode"
  def self.enabled?
    return true unless CmsSchema.available?(:marketplace_contents)
    setting = MarketplaceContent.find_by(key: KEY)
    setting.nil? ? true : setting.active?
  end

  # Keep a short durable CMS-side audit until the dedicated migration is present.
  def self.recent_history
    return [] unless CmsSchema.available?(:marketplace_contents)
    JSON.parse(MarketplaceContent.find_by(key: KEY)&.body.presence || "[]")
  rescue JSON::ParserError
    []
  end

  def self.change!(enabled:, actor:)
    raise ActiveRecord::RecordNotFound unless actor&.super_admin?
    MarketplaceContent.transaction do
      setting = MarketplaceContent.lock.find_or_initialize_by(key: KEY)
      previous = setting.persisted? ? setting.active_in_database : true
      event = {"at" => Time.current.utc.iso8601, "actor_id" => actor.id, "enabled" => enabled}
      history = JSON.parse(setting.body.presence || "[]") rescue []
      setting.assign_attributes(title: "Modo preapertura", active: enabled,
        updated_by: actor, body: (history.last(8) + [event]).to_json)
      setting.save!
      if MarketplaceModeChange.table_exists?
        MarketplaceModeChange.create!(enabled: enabled, previous_enabled: previous, user: actor)
      end
    end
  end

end
