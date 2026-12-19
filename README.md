# Poselog

Suivi de chantier pour les équipes de pose (cuisines, salles de bains, mobilier), pensé pour les projets à nombreux logements identiques : résidence étudiante, hôtel, EHPAD, programme immobilier.

> **Projet de démonstration** : données fictives, aucun lien avec une entreprise réelle. Les procès-verbaux et devis générés n'ont aucune valeur contractuelle.

## Ce que fait l'application (étapes 1 à 3)

- **Chantiers et logements** : tableau de bord avec l'avancement global et par logement.
- **Checklist de pose** créée automatiquement pour chaque logement (cuisine, salle de bains, mobilier), à cocher depuis le téléphone.
- **Réserves** : le poseur décrit le défaut (et joint une photo). L'IA propose la catégorie, la gravité et une reformulation ; il peut imposer la gravité. Sans clé API, ou si l'IA échoue, des règles par mots-clés prennent le relais.
- **PV de réception** imprimable par logement : travaux faits, réserves, conclusion. Un logement n'est « réceptionnable » que si tout est posé et qu'aucune réserve n'est ouverte.

- **Devis** par chantier : lignes tirées d'un catalogue de prestations fictif ou lignes libres, totaux HT, TVA par taux et TTC calculés en centimes, version imprimable. Statuts brouillon → envoyé → accepté ou refusé ; **un devis envoyé ne se modifie plus**.
- **Proposition de lignes par l'IA** : on décrit le besoin en une phrase, l'IA choisit des prestations du catalogue et des quantités. **Elle ne choisit jamais un prix** (ils viennent du catalogue) ; codes inconnus, quantités absurdes et doublons sont rejetés. Sans clé API, des règles par mots-clés prennent le relais.

- **Configurateur de cuisine simplifié** : forme (linéaire, L, U) et longueurs de murs, puis implantation en caissons standard (le moins de caissons possible, joues de finition pour le reste), placement de l'évier, du lave-vaisselle et de la plaque, plan vu de dessus et **vue en volume isométrique** dessinés en SVG côté serveur (sans JavaScript, angle de vue fixe), caissons d'angle aux coins (jamais d'évier ni de plaque dans un angle), nomenclature, estimation de pose, et création d'un devis de pose en brouillon. Il avertit quand l'évier et la plaque sont trop proches. **Limites assumées** : caissons bas uniquement, angles traités comme des retours, sans fenêtres ni arrivées d'eau, fourniture non chiffrée.

## Choix de conception

- L'IA **propose**, la personne décide : la gravité choisie à la main l'emporte toujours.
- Le texte dicté est traité comme une **donnée** pour le modèle (balises `<reserve>` non refermables), et la réponse est validée contre un vocabulaire fermé.
- Photos : JPEG, PNG ou WebP, 5 Mo maximum.
- Accès protégé par un mot de passe (`POSELOG_PASSWORD`). En production, sans mot de passe configuré, l'application répond 503.
- Aucune clé dans le code : `ANTHROPIC_API_KEY` (facultative) et `ANTHROPIC_MODEL` viennent de l'environnement.

## Démarrer

```bash
bundle install
bin/rails db:setup      # crée la base et charge les données fictives
bin/rails server
```

Tests et contrôles : `bin/rails test`, `bin/rubocop`, `bin/brakeman`, `bin/bundler-audit` (lancés aussi par la CI GitHub).

Ruby 3.3.14 ou plus (correctif de sécurité), Rails 8, SQLite, libvips pour les miniatures de photos.
