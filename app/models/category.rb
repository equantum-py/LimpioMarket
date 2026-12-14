class Category < ApplicationRecord
  belongs_to :parent, class_name: "Category", optional: true
  has_many :children, class_name: "Category", foreign_key: :parent_id, dependent: :restrict_with_error, inverse_of: :parent
  has_many :products, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :prevent_cycles

  scope :visible, -> { where(active: true) }

  private

  def prevent_cycles
    return if parent_id.blank?
    if parent_id == id
      errors.add(:parent, "no puede ser la misma categoría")
      return
    end
    ancestor = parent
    visited = []
    while ancestor
      if ancestor == self || visited.include?(ancestor.id)
        errors.add(:parent, "no puede crear un ciclo de categorías")
        break
      end
      visited << ancestor.id
      ancestor = ancestor.parent
    end
  end
end
