class ContentPage < ApplicationRecord
  RESERVED_SLUGS = %w[admin seller checkouts users assets rails sitemap.xml].freeze
  belongs_to :updated_by, class_name: "User", optional: true
  belongs_to :share_media_asset, class_name: "MediaAsset", optional: true
  validates :title, presence: true, length: { maximum: 150 }
  validates :slug, presence: true, uniqueness: { case_sensitive: false },
    format: { with: /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/, message: "solo admite minúsculas, números y guiones" },
    exclusion: { in: RESERVED_SLUGS }
  validates :seo_title, length: { maximum: 70 }, allow_blank: true
  validates :meta_description, length: { maximum: 160 }, allow_blank: true
  validates :body, length: { maximum: 30000 }, allow_blank: true
  scope :live, -> { where(published: true) }

  def safe_body
    ActionController::Base.helpers.sanitize(body.to_s,
      tags: %w[p h2 h3 h4 strong em ul ol li a blockquote br img],
      attributes: %w[href src alt title loading])
  end
end
