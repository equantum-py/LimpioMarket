class MarketplaceBanner < ApplicationRecord
  PLACEMENTS = %w[home_carousel home_secondary category store campaign].freeze
  belongs_to :category, optional: true
  belongs_to :store, optional: true
  belongs_to :updated_by, class_name: "User", optional: true
  has_one_attached :desktop_image
  has_one_attached :mobile_image

  validates :title, presence: true, length: { maximum: 150 }
  validates :description, length: { maximum: 700 }, allow_blank: true
  validates :button_label, length: { maximum: 50 }, allow_blank: true
  validates :button_url, format: { with: %r{\A/(?!/)[^\r\n]*\z}, message: "debe comenzar con / y ser un enlace interno" }, allow_blank: true
  validates :placement, inclusion: { in: PLACEMENTS }
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :desktop_required_when_published
  validate :valid_schedule
  validate :matching_placement
  validate :validate_image_uploads

  scope :visible, ->(now = Time.current) { where(published: true).where(id: ActiveStorage::Attachment.where(record_type: "MarketplaceBanner", name: "desktop_image").select(:record_id)).where("starts_at IS NULL OR starts_at <= ?", now).where("ends_at IS NULL OR ends_at > ?", now) }
  scope :ordered, -> { order(:position, :id) }

  def lifecycle(now = Time.current)
    return "Borrador" unless published?
    return "Sin imagen" unless desktop_image.attached?
    return "Programado" if starts_at && starts_at > now
    return "Vencido" if ends_at && ends_at <= now
    "Publicado"
  end

  private

  def desktop_required_when_published
    errors.add(:desktop_image, "es obligatoria para publicar el banner") if published? && !desktop_image.attached?
  end

  def valid_schedule
    errors.add(:ends_at, "debe ser posterior al inicio") if starts_at && ends_at && ends_at <= starts_at
  end

  def matching_placement
    errors.add(:category, "es obligatoria para esta ubicación") if placement == "category" && !category
    errors.add(:store, "es obligatorio para esta ubicación") if placement == "store" && !store
  end

  def validate_image_uploads
    [desktop_image, mobile_image].each do |image|
      next unless image.attached?
      errors.add(:base, "El almacenamiento de imágenes no está configurado") if Rails.configuration.active_storage.service == :disabled
      errors.add(:base, "Solo se admiten imágenes JPG, PNG y WebP") unless image.blob.content_type.in?(%w[image/jpeg image/png image/webp])
      errors.add(:base, "Cada imagen debe pesar 5 MB o menos") if image.blob.byte_size > 5.megabytes
    end
  end
end
