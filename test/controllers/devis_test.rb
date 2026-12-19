require "test_helper"

class DevisParcoursTest < ActionDispatch::IntegrationTest
  setup { @chantier = creer_chantier }

  def nouveau_devis(objet: "Cuisines bâtiment A")
    post chantier_devis_index_path(@chantier), params: { devis: { objet: objet } }
    Devis.order(:id).last
  end

  test "création d'un devis puis ajout de lignes du catalogue" do
    devis = nouveau_devis
    assert_redirected_to devis_path(devis)

    post devis_lignes_path(devis), params: { ligne: { prestation: "plan_travail", quantite: "3,5" } }
    assert_equal 1, devis.lignes.count
    assert_equal 27_300, devis.reload.total_ht_cents

    get devis_path(devis)
    assert_response :success
    assert_includes response.body, "273,00 €"
    assert_includes response.body, "300,30 €" # TTC : 273 + 27,30
  end

  test "ligne libre avec prix en euros à virgule" do
    devis = nouveau_devis
    post devis_lignes_path(devis), params: { ligne: { prestation: "", designation: "Joint silicone", quantite: "2", unite: "u", prix_euros: "12,50", tva_taux: "10" } }
    assert_equal 1_250, devis.lignes.first.prix_unitaire_cents
    assert_equal 2_500, devis.reload.total_ht_cents
  end

  test "une quantité invalide est refusée avec un message" do
    devis = nouveau_devis
    post devis_lignes_path(devis), params: { ligne: { prestation: "douche", quantite: "abc" } }
    assert_equal 0, devis.lignes.count
    follow_redirect!
    assert_select ".flash.ko"
  end

  test "un prix négatif ou une TVA inconnue sont refusés" do
    devis = nouveau_devis
    post devis_lignes_path(devis), params: { ligne: { designation: "x", quantite: "1", prix_euros: "-5", tva_taux: "10" } }
    post devis_lignes_path(devis), params: { ligne: { designation: "x", quantite: "1", prix_euros: "5", tva_taux: "7" } }
    assert_equal 0, devis.lignes.count
  end

  test "après envoi, plus aucune modification" do
    devis = nouveau_devis
    devis.ajouter_prestation!("douche", 1)
    patch statut_devis_path(devis, statut: "envoye")
    assert devis.reload.envoye?

    post devis_lignes_path(devis), params: { ligne: { prestation: "douche", quantite: "1" } }
    assert_equal 1, devis.lignes.count
    delete ligne_path(devis.lignes.first)
    assert_equal 1, devis.lignes.count
    delete devis_path(devis)
    assert Devis.exists?(devis.id)
  end

  test "un devis vide ne s'envoie pas et un statut inconnu est refusé" do
    devis = nouveau_devis
    patch statut_devis_path(devis, statut: "envoye")
    assert devis.reload.brouillon?
    patch statut_devis_path(devis, statut: "nimporte")
    assert devis.reload.brouillon?
  end

  test "un brouillon se supprime" do
    devis = nouveau_devis
    assert_difference -> { Devis.count }, -1 do
      delete devis_path(devis)
    end
  end

  test "la version imprimable porte la mention de démonstration" do
    devis = nouveau_devis
    devis.ajouter_prestation!("douche", 2)
    get imprimer_devis_path(devis)
    assert_response :success
    assert_includes response.body, "sans valeur contractuelle"
    assert_includes response.body, devis.numero
  end

  test "objet obligatoire" do
    post chantier_devis_index_path(@chantier), params: { devis: { objet: "" } }
    assert_response :unprocessable_entity
  end

  test "le chantier liste ses devis" do
    nouveau_devis(objet: "Salles de bains")
    get chantier_path(@chantier)
    assert_includes response.body, "Salles de bains"
  end

  test "la proposition automatique ajoute des lignes au catalogue" do
    cle = ENV.delete("ANTHROPIC_API_KEY")
    devis = nouveau_devis
    post suggerer_devis_path(devis), params: { besoin: "6 ml de plan de travail et un évier" }
    assert_equal %w[evier_robinet plan_travail], devis.lignes.map { |l| Prestation::TOUTES.find { |p| p.libelle == l.designation }.code }.sort
    assert_equal 6, devis.lignes.find_by(unite: "ml").quantite
  ensure
    ENV["ANTHROPIC_API_KEY"] = cle if cle
  end

  test "la proposition est refusée sur un devis envoyé ou sans correspondance" do
    cle = ENV.delete("ANTHROPIC_API_KEY")
    devis = nouveau_devis
    post suggerer_devis_path(devis), params: { besoin: "Repeindre la façade" }
    assert_equal 0, devis.lignes.count
    devis.ajouter_prestation!("douche", 1)
    patch statut_devis_path(devis, statut: "envoye")
    post suggerer_devis_path(devis), params: { besoin: "une douche" }
    assert_equal 1, devis.lignes.count
  ensure
    ENV["ANTHROPIC_API_KEY"] = cle if cle
  end
end
