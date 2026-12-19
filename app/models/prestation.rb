# Catalogue de prestations FICTIF (prix inventés pour la démonstration).
# Sert de seule source de prix : l'IA peut choisir une prestation et une quantité,
# jamais un prix.
class Prestation
  Item = Struct.new(:code, :libelle, :unite, :prix_cents, :tva_taux, :mots, keyword_init: true)

  TOUTES = [
    Item.new(code: "cuisine_meubles", libelle: "Pose de meubles de cuisine (hauts et bas)", unite: "ml", prix_cents: 9500, tva_taux: 10, mots: %w[meuble caisson cuisine élément]),
    Item.new(code: "plan_travail", libelle: "Pose et découpe de plan de travail", unite: "ml", prix_cents: 7800, tva_taux: 10, mots: [ "plan de travail", "plan", "découpe" ]),
    Item.new(code: "evier_robinet", libelle: "Pose d'évier et robinetterie", unite: "u", prix_cents: 14000, tva_taux: 10, mots: %w[évier evier robinet mitigeur]),
    Item.new(code: "electromenager", libelle: "Pose et raccordement d'électroménager encastrable", unite: "u", prix_cents: 6500, tva_taux: 10, mots: %w[four hotte plaque lave-vaisselle frigo électroménager]),
    Item.new(code: "credence", libelle: "Pose de crédence", unite: "ml", prix_cents: 4200, tva_taux: 10, mots: %w[crédence credence]),
    Item.new(code: "vasque_meuble", libelle: "Pose de meuble vasque", unite: "u", prix_cents: 11000, tva_taux: 10, mots: %w[vasque lavabo]),
    Item.new(code: "douche", libelle: "Pose de paroi ou receveur de douche", unite: "u", prix_cents: 24000, tva_taux: 10, mots: %w[douche receveur paroi]),
    Item.new(code: "miroir_accessoires", libelle: "Pose de miroir et accessoires de salle de bains", unite: "u", prix_cents: 3500, tva_taux: 10, mots: %w[miroir accessoire]),
    Item.new(code: "lit_armoire", libelle: "Montage et fixation de lit ou d'armoire", unite: "u", prix_cents: 9000, tva_taux: 10, mots: %w[lit armoire penderie]),
    Item.new(code: "bureau_rangement", libelle: "Montage de bureau ou de rangement", unite: "u", prix_cents: 5500, tva_taux: 10, mots: %w[bureau rangement placard étagère]),
    Item.new(code: "depose", libelle: "Dépose de l'existant et évacuation", unite: "forfait", prix_cents: 18000, tva_taux: 10, mots: %w[dépose depose évacuation]),
    Item.new(code: "deplacement", libelle: "Frais de déplacement", unite: "forfait", prix_cents: 4500, tva_taux: 20, mots: %w[déplacement deplacement])
  ].freeze

  TVA_TAUX = [ 5.5, 10, 20 ].freeze

  def self.par_code(code) = TOUTES.find { |p| p.code == code.to_s }
end
