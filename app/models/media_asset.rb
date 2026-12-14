class MediaAsset < ApplicationRecord
  MAX_SIZE = 5.megabytes
  FORMATS = %w[image/png image/jpeg image/webp].freeze
  has_one_attached :file
  belongs_to :uploaded_by, class_name: "User", optional: true
  has_many :home_sections, dependent: :restrict_with_error
  has_many :shared_pages, class_name: "ContentPage", foreign_key: :share_media_asset_id, dependent: :restrict_with_error
  validates :name, presence: true, length: { maximum: 140 }
  validates :alt_text, length: { maximum: 250 }, allow_blank: true
  validates :checksum, presence: true, uniqueness: true
  validate :validate_attachment
  before_destroy :ensure_unused

  def used_by
    return [] unless file.attached?
    ActiveStorage::Attachment.where(blob_id: file.blob_id).where.not(record_type: "MediaAsset", record_id: id).to_a
  end

  def filename = file.attached? ? file.filename.to_s : "-"
  def bytes = file.attached? ? file.byte_size : 0
  def mime_type = file.attached? ? file.content_type : ""

  private

  def ensure_unused
    if used_by.any? || home_sections.exists? || shared_pages.exists?
      errors.add(:base, "La imagen está siendo utilizada en contenido comercial")
      throw :abort
    end
  end

  def validate_attachment
    unless file.attached?
      errors.add(:file, "es obligatorio")
      return
    end
    errors.add(:file, "requiere almacenamiento persistente configurado") if Rails.configuration.active_storage.service == :disabled
    errors.add(:file, "debe ser JPG, PNG o WebP") unless FORMATS.include?(file.blob.content_type)
    errors.add(:file, "no puede superar 5 MB") if file.blob.byte_size > MAX_SIZE
  end
end
