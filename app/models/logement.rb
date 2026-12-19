class Logement < ApplicationRecord
  CHECKLIST = {
    "cuisine" => [ "Dépose de l'existant", "Pose des meubles hauts et bas", "Pose du plan de travail", "Raccordements eau et évacuation", "Pose de l'électroménager", "Joints et finitions" ],
    "salle_de_bains" => [ "Pose du meuble vasque", "Pose du miroir et de l'éclairage", "Raccordements", "Joints et finitions" ],
    "mobilier" => [ "Livraison et déballage", "Montage du mobilier", "Réglages portes et tiroirs", "Évacuation des emballages" ]
  }.freeze
  CATEGORIES = { "cuisine" => "Cuisine", "salle_de_bains" => "Salle de bains", "mobilier" => "Mobilier" }.freeze

  belongs_to :chantier
  has_many :taches, dependent: :destroy
  has_many :reserves, dependent: :destroy

  validates :reference, presence: true, length: { maximum: 30 }, uniqueness: { scope: :chantier_id }

  after_create :creer_checklist

  def avancement
    return 0 if taches.none?
    (taches.where(fait: true).count * 100.0 / taches.count).round
  end

  def termine? = taches.any? && taches.where(fait: false).none?
  def reserves_ouvertes = reserves.where(statut: "ouverte")

  # Prêt pour la réception : tout est posé et aucune réserve ouverte.
  def receptionnable? = termine? && reserves_ouvertes.none?

  private

  def creer_checklist
    CHECKLIST.each do |categorie, libelles|
      libelles.each { |libelle| taches.create!(categorie: categorie, libelle: libelle) }
    end
  end
end
