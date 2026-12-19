require "test_helper"

class DevisTest < ActiveSupport::TestCase
  setup do
    @chantier = Chantier.create!(nom: "Résidence test", type_ouvrage: "residence_etudiante")
    @devis = @chantier.devis.create!(objet: "Cuisines bâtiment A")
  end

  test "le numéro est attribué à la création" do
    assert_match(/\AD-\d{4}-\d{4}\z/, @devis.numero)
  end

  test "les totaux sont calculés en centimes avec la TVA par taux" do
    @devis.ajouter_prestation!("plan_travail", 3.5)   # 3,5 x 78 EUR = 273 EUR à 10 %
    @devis.ajouter_prestation!("deplacement", 1)      # 45 EUR à 20 %
    assert_equal 31_800, @devis.total_ht_cents
    assert_equal 2_730 + 900, @devis.total_tva_cents
    assert_equal 35_430, @devis.total_ttc_cents
    assert_equal [ 10.to_d, 20.to_d ], @devis.tva_par_taux.keys
  end

  test "l'arrondi se fait au centime le plus proche" do
    @devis.lignes.create!(designation: "Test", quantite: 0.33, unite: "u", prix_unitaire_cents: 1005, tva_taux: 10)
    assert_equal 332, @devis.total_ht_cents # 331,65 -> 332
  end

  test "le prix vient du catalogue, pas de l'appelant" do
    ligne = @devis.ajouter_prestation!("douche", 2)
    assert_equal Prestation.par_code("douche").prix_cents, ligne.prix_unitaire_cents
    assert_raises(ArgumentError) { @devis.ajouter_prestation!("inconnue", 1) }
  end

  test "les lignes invalides sont refusées" do
    assert_not @devis.lignes.build(designation: "x", quantite: 0, unite: "u", prix_unitaire_cents: 100, tva_taux: 10).valid?
    assert_not @devis.lignes.build(designation: "x", quantite: 1, unite: "u", prix_unitaire_cents: -5, tva_taux: 10).valid?
    assert_not @devis.lignes.build(designation: "x", quantite: 1, unite: "u", prix_unitaire_cents: 100, tva_taux: 7).valid?
  end

  test "un devis vide ne peut pas être envoyé" do
    assert_raises(ArgumentError) { @devis.passer_a!("envoye") }
  end

  test "les statuts ne reviennent pas en arrière" do
    @devis.ajouter_prestation!("douche", 1)
    @devis.passer_a!("envoye")
    @devis.passer_a!("accepte")
    assert_raises(ArgumentError) { @devis.passer_a!("brouillon") }
    assert_raises(ArgumentError) { @devis.passer_a!("refuse") }
  end

  test "un devis envoyé n'est plus modifiable" do
    ligne = @devis.ajouter_prestation!("douche", 1)
    @devis.passer_a!("envoye")
    assert_raises(ActiveRecord::RecordInvalid) { @devis.ajouter_prestation!("douche", 1) }
    assert_not ligne.destroy
    assert_equal 1, @devis.lignes.count
  end

  test "supprimer un chantier supprime ses devis" do
    @devis.ajouter_prestation!("douche", 1)
    @devis.passer_a!("envoye")
    assert_difference -> { Devis.count }, -1 do
      @chantier.destroy
    end
  end
end
