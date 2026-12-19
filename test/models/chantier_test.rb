require "test_helper"

class ChantierTest < ActiveSupport::TestCase
  test "un logement reçoit sa checklist de pose complète" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    assert_equal Logement::CHECKLIST.values.flatten.size, logement.taches.count
  end

  test "l'avancement du chantier suit les tâches cochées" do
    chantier = creer_chantier
    assert_equal 0, chantier.avancement
    logement = chantier.logements.create!(reference: "A-1")
    logement.taches.limit(logement.taches.count / 2).each(&:basculer!)
    assert_equal 50, chantier.avancement
  end

  test "dates incohérentes refusées" do
    chantier = Chantier.new(nom: "X", type_ouvrage: "hotel", date_debut: Date.new(2026, 5, 1), date_fin_prevue: Date.new(2026, 4, 1))
    assert_not chantier.valid?
  end

  test "type d'ouvrage inconnu refusé" do
    assert_not Chantier.new(nom: "X", type_ouvrage: "chateau").valid?
  end

  test "la référence d'un logement est unique dans un chantier" do
    chantier = creer_chantier
    chantier.logements.create!(reference: "A-1")
    assert_not chantier.logements.new(reference: "A-1").valid?
    assert creer_chantier(nom: "Autre").logements.new(reference: "A-1").valid?
  end

  test "réceptionnable seulement si tout est posé et sans réserve ouverte" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    assert_not logement.receptionnable?
    logement.taches.each(&:basculer!)
    assert logement.receptionnable?
    reserve = logement.reserves.create!(description: "Rayure", categorie: "cuisine")
    assert_not logement.receptionnable?
    reserve.update!(statut: "levee")
    assert logement.receptionnable?
  end

  test "une tâche peut être cochée puis décochée" do
    tache = creer_chantier.logements.create!(reference: "A-1").taches.first
    tache.basculer!
    assert tache.fait && tache.fait_le
    tache.basculer!
    assert_not tache.fait
    assert_nil tache.fait_le
  end
end
