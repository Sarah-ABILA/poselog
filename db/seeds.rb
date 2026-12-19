# Données fictives de démonstration : aucun lien avec un client ou un chantier réel.
return if Chantier.exists?

residence = Chantier.create!(nom: "Résidence Les Lavandières (démo)", client: "Promoteur fictif", adresse: "12 avenue du Port, 83400 Hyères", type_ouvrage: "residence_etudiante", date_debut: Date.current - 20, date_fin_prevue: Date.current + 40)
%w[A-101 A-102 A-103 A-201 A-202].each_with_index { |ref, i| residence.logements.create!(reference: ref, etage: ref[2].to_i) }
residence.logements.each_with_index do |logement, i|
  logement.taches.limit(4 + i * 2).each(&:basculer!)
end
residence.logements.find_by(reference: "A-102").reserves.create!(description: "Rayure sur le plan de travail près de l'évier", gravite: "mineure", categorie: "cuisine", resume_ia: "Rayure sur le plan de travail")
residence.logements.find_by(reference: "A-103").reserves.create!(description: "Fuite au siphon de la vasque", gravite: "bloquante", categorie: "salle_de_bains", resume_ia: "Fuite au siphon de la vasque")

ehpad = Chantier.create!(nom: "EHPAD Le Clos (démo)", client: "Gestionnaire fictif", adresse: "5 rue des Oliviers, 83000 Toulon", type_ouvrage: "ehpad", date_debut: Date.current - 5, date_fin_prevue: Date.current + 90)
%w[101 102 103].each { |ref| ehpad.logements.create!(reference: ref, etage: 1) }

devis = residence.devis.create!(objet: "Pose des cuisines et salles de bains, bâtiment A", valide_jusqu_au: Date.current + 30)
devis.ajouter_prestation!("cuisine_meubles", 18)
devis.ajouter_prestation!("plan_travail", 9.5)
devis.ajouter_prestation!("evier_robinet", 5)
devis.ajouter_prestation!("vasque_meuble", 5)
devis.ajouter_prestation!("deplacement", 1)
