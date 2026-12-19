class Reserve < ApplicationRecord
  GRAVITES = { "mineure" => "Mineure", "majeure" => "Majeure", "bloquante" => "Bloquante" }.freeze
  STATUTS = %w[ouverte levee].freeze

  belongs_to :logement
  has_one_attached :photo

  validates :description, presence: true, length: { maximum: 1000 }
  validates :gravite, inclusion: { in: GRAVITES.keys }
  validates :categorie, inclusion: { in: Logement::CATEGORIES.keys }, allow_nil: true
  validates :statut, inclusion: { in: STATUTS }
  validate :photo_acceptable

  scope :ouvertes, -> { where(statut: "ouverte") }

  def ouverte? = statut == "ouverte"

  private

  def photo_acceptable
    return unless photo.attached?
    errors.add(:photo, "doit être une image JPEG, PNG ou WebP") unless photo.content_type.in?(%w[image/jpeg image/png image/webp])
    errors.add(:photo, "est trop lourde (5 Mo maximum)") if photo.byte_size > 5.megabytes
  end
end
