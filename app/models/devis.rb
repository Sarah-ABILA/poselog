class Devis < ApplicationRecord
  self.table_name = "devis"

  STATUTS = {
    "brouillon" => "Brouillon",
    "envoye" => "Envoyé",
    "accepte" => "Accepté",
    "refuse" => "Refusé"
  }.freeze
  # Un devis ne revient jamais en arrière : brouillon -> envoyé -> accepté ou refusé.
  TRANSITIONS = { "brouillon" => %w[envoye], "envoye" => %w[accepte refuse] }.freeze

  belongs_to :chantier
  has_many :lignes, class_name: "LigneDevis", dependent: :destroy

  validates :objet, presence: true, length: { maximum: 160 }
  validates :statut, inclusion: { in: STATUTS.keys }

  after_create :attribuer_numero

  STATUTS.each_key { |s| define_method(:"#{s}?") { statut == s } }

  def statut_libelle = STATUTS.fetch(statut)

  def peut_passer_a?(nouveau) = TRANSITIONS.fetch(statut, []).include?(nouveau)

  def passer_a!(nouveau)
    raise ArgumentError, "Transition impossible : #{statut} -> #{nouveau}" unless peut_passer_a?(nouveau)
    raise ArgumentError, "Un devis vide ne peut pas être envoyé" if nouveau == "envoye" && lignes.none?
    update!(statut: nouveau)
  end

  def total_ht_cents = lignes.sum(&:total_ht_cents)

  # TVA calculée par taux sur le total HT de ce taux, arrondie une seule fois.
  def tva_par_taux
    lignes.group_by(&:tva_taux).transform_values do |ls|
      base = ls.sum(&:total_ht_cents)
      { base_cents: base, tva_cents: (base * ls.first.tva_taux / 100).round }
    end.sort.to_h
  end

  def total_tva_cents = tva_par_taux.values.sum { |v| v[:tva_cents] }
  def total_ttc_cents = total_ht_cents + total_tva_cents

  # Ajoute une ligne tirée du catalogue : le prix vient du catalogue, jamais de l'appelant.
  def ajouter_prestation!(code, quantite)
    prestation = Prestation.par_code(code) or raise ArgumentError, "Prestation inconnue"
    lignes.create!(designation: prestation.libelle, quantite: quantite, unite: prestation.unite,
                   prix_unitaire_cents: prestation.prix_cents, tva_taux: prestation.tva_taux)
  end

  private

  def attribuer_numero
    update_column(:numero, format("D-%<annee>d-%<id>04d", annee: created_at.year, id: id))
  end
end
