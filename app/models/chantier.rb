class Chantier < ApplicationRecord
  TYPES = {
    "residence_etudiante" => "Résidence étudiante",
    "hotel" => "Hôtel / résidence de loisirs",
    "ehpad" => "EHPAD",
    "programme_immobilier" => "Programme immobilier",
    "magasin" => "Agencement de magasin"
  }.freeze

  has_many :logements, dependent: :destroy
  has_many :reserves, through: :logements
  has_many :devis, dependent: :destroy

  validates :nom, presence: true, length: { maximum: 120 }
  validates :type_ouvrage, inclusion: { in: TYPES.keys }
  validate :dates_coherentes

  def type_libelle = TYPES.fetch(type_ouvrage)

  # Avancement = part des tâches de pose terminées, tous logements confondus.
  def avancement
    total = Tache.joins(:logement).where(logements: { chantier_id: id }).count
    return 0 if total.zero?
    (Tache.joins(:logement).where(logements: { chantier_id: id }, fait: true).count * 100.0 / total).round
  end

  def reserves_ouvertes = reserves.where(statut: "ouverte")

  private

  def dates_coherentes
    return unless date_debut && date_fin_prevue && date_fin_prevue < date_debut
    errors.add(:date_fin_prevue, "doit être après la date de début")
  end
end
