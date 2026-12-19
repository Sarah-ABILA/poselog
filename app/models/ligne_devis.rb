class LigneDevis < ApplicationRecord
  self.table_name = "lignes_devis"

  belongs_to :devis

  validates :designation, presence: true, length: { maximum: 200 }
  validates :quantite, numericality: { greater_than: 0, less_than_or_equal_to: 10_000 }
  validates :unite, presence: true, length: { maximum: 10 }
  validates :prix_unitaire_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 100_000_000 }
  validates :tva_taux, inclusion: { in: Prestation::TVA_TAUX.map(&:to_d) }
  validate :devis_modifiable, on: :create

  before_destroy :devis_modifiable_avant_suppression, prepend: true

  # Total HT de la ligne en centimes, arrondi au centime le plus proche.
  def total_ht_cents = (quantite * prix_unitaire_cents).round

  private

  def devis_modifiable
    errors.add(:base, "Ce devis n'est plus modifiable") if devis && !devis.brouillon?
  end

  def devis_modifiable_avant_suppression
    return if devis.nil? || devis.brouillon? || destroyed_by_association
    errors.add(:base, "Ce devis n'est plus modifiable")
    throw :abort
  end
end
