class HomeSection < ApplicationRecord
  KINDS = %w[carousel featured_categories featured_stores featured_products newest_products selected_products banners benefits text_image].freeze
  belongs_to :updated_by, class_name: "User", optional: true
  belongs_to :media_asset, optional: true
  validates :kind, inclusion: { in: KINDS }
  validates :title, length: { maximum: 140 }
  validates :description, length: { maximum: 700 }, allow_blank: true
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :item_limit, numericality: { only_integer: true, in: 1..24 }
  validate :selected_ids_are_safe
  scope :live, -> { where(published: true).order(:position, :id) }

  def selected_ids=(value)
    parsed = value.is_a?(String) ? value.split(/[,\s]+/) : value
    super(Array(parsed).reject(&:blank?).map(&:to_i).select(&:positive?).uniq.first(24))
  end

  private

  def selected_ids_are_safe
    errors.add(:selected_ids, "debe contener identificadores válidos") unless selected_ids.is_a?(Array) && selected_ids.all? { |id| id.is_a?(Integer) && id.positive? }
  end
end
