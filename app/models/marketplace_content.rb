class MarketplaceContent < ApplicationRecord
  KEYS = %w[home_hero home_announcement preopening_mode].freeze
  has_one_attached :image
  validate :storage_ready_for_image
  belongs_to :updated_by, class_name: "User", optional: true
  validates :key, inclusion: { in: KEYS }, uniqueness: true
  validates :title, length: { maximum: 150 }
  validates :body, length: { maximum: 900 }, allow_blank: true
  validates :button_label, length: { maximum: 42 }, allow_blank: true
  validates :button_url, format: { with: %r{\A/(?!/)[^\r\n]*\z}, message: "debe ser un enlace interno que empiece con /" }, allow_blank: true
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :safe_image

  def self.hero = find_by(key: "home_hero", active: true)

  private
  def storage_ready_for_image
    if image.attached? && Rails.configuration.active_storage.service == :disabled
      errors.add(:image, "requiere almacenamiento de archivos configurado para publicar imágenes")
    end
  end

  def safe_image
    return unless image.attached?
    if !image.blob.content_type.in?(%w[image/jpeg image/png image/webp])
      errors.add(:image, "solo admite imágenes JPG, PNG o WebP")
    end
    if image.blob.byte_size > 5.megabytes
      errors.add(:image, "no puede superar los 5 MB")
    end
  end
end
