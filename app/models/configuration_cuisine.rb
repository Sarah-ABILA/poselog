# Configurateur de cuisine SIMPLIFIÉ : à partir de la forme de la pièce et des longueurs
# de murs, calcule une implantation en caissons standard, propose une nomenclature et
# les lignes d'un devis de POSE (le catalogue ne chiffre que la pose, pas la fourniture).
# Simplifications assumées : caissons bas uniquement, angles traités comme des retours de
# 60 cm de profondeur, pas de gestion des fenêtres, portes ni arrivées d'eau.
class ConfigurationCuisine
  include ActiveModel::Model
  include ActiveModel::Attributes

  FORMES = { "droite" => "Linéaire (un mur)", "L" => "En L (deux murs)", "U" => "En U (trois murs)" }.freeze
  CAISSONS = [ 90, 80, 60, 45, 40, 30 ].freeze # largeurs standard en cm
  PROFONDEUR = 60
  LONGUEUR_MIN = 120
  LONGUEUR_MAX = 1000
  LARGEUR_EVIER = 80
  LARGEUR_LAVE_VAISSELLE = 60
  LARGEUR_PLAQUE = 60
  DISTANCE_MINI_EVIER_PLAQUE = 60
  LARGEUR_COIN = 60

  Item = Struct.new(:genre, :largeur, keyword_init: true)
  Run = Struct.new(:nom, :x, :y, :sens, :longueur, :libre, :items, :fin, :coin_fin, keyword_init: true) do
    # Rectangles à dessiner : [x, y, largeur, hauteur, item], en cm, vue de dessus.
    def rectangles
      curseur = 0
      items.map do |item|
        r = sens == :h ? [ x + curseur, y, item.largeur, PROFONDEUR, item ] : [ x, y + curseur, PROFONDEUR, item.largeur, item ]
        curseur += item.largeur
        r
      end
    end
  end

  attribute :forme, :string, default: "droite"
  attribute :a, :integer, default: 300
  attribute :b, :integer, default: 240
  attribute :c, :integer, default: 240
  attribute :evier, :boolean, default: true
  attribute :lave_vaisselle, :boolean, default: true
  attribute :plaque, :boolean, default: true
  attribute :hotte, :boolean, default: true
  attribute :credence, :boolean, default: true
  attribute :depose, :boolean, default: false

  validates :forme, inclusion: { in: FORMES.keys }
  validates :a, numericality: { only_integer: true, in: LONGUEUR_MIN..LONGUEUR_MAX }
  validates :b, numericality: { only_integer: true, in: LONGUEUR_MIN..LONGUEUR_MAX }, if: -> { forme.in?(%w[L U]) }
  validates :c, numericality: { only_integer: true, in: LONGUEUR_MIN..LONGUEUR_MAX }, if: -> { forme == "U" }
  validate :hotte_avec_plaque
  validate :lave_vaisselle_avec_evier

  # Découpe une longueur en caissons standard : le moins de caissons possible pour
  # combler au mieux. Renvoie [largeurs (décroissantes), reste en cm].
  def self.decouper(longueur)
    dp = Array.new(longueur + 1)
    dp[0] = [ 0, nil ]
    (1..longueur).each do |s|
      CAISSONS.each do |w|
        next if w > s || dp[s - w].nil?
        nb = dp[s - w][0] + 1
        dp[s] = [ nb, w ] if dp[s].nil? || nb < dp[s][0]
      end
    end
    atteint = longueur.downto(0).find { |s| dp[s] }
    largeurs = []
    s = atteint
    while s > 0
      largeurs << dp[s][1]
      s -= dp[s][1]
    end
    [ largeurs.sort.reverse, longueur - atteint ]
  end

  # Les murs successifs. Les retours perdent la profondeur du mur de fond (angle).
  def geometrie
    runs = [ [ "Mur du fond", 0, 0, :h, a ] ]
    runs << [ "Retour gauche", 0, PROFONDEUR, :v, b - PROFONDEUR ] if forme.in?(%w[L U])
    runs << [ "Retour droit", a - PROFONDEUR, PROFONDEUR, :v, c - PROFONDEUR ] if forme == "U"
    runs
  end

  def hauteur_plan = forme == "droite" ? PROFONDEUR : [ b, (forme == "U" ? c : 0) ].max
  def largeur_plan = a

  def implantation
    @implantation ||= calculer_implantation
  end

  def runs = implantation[:runs]
  def avertissements = implantation[:avertissements]

  def longueur_totale_cm = runs.sum(&:longueur)

  # Nomenclature : combien de caissons de chaque largeur, plus les éléments spéciaux.
  def nomenclature
    items = runs.flat_map(&:items)
    caissons = items.select { |i| i.genre == :caisson }.group_by(&:largeur).transform_values(&:size).sort.reverse.to_h
    { caissons: caissons,
      coins: items.count { |i| i.genre == :coin },
      evier: items.count { |i| i.genre == :evier },
      lave_vaisselle: items.count { |i| i.genre == :lave_vaisselle },
      plaque: items.count { |i| i.genre == :plaque },
      joues: items.select { |i| i.genre == :joue }.map(&:largeur) }
  end

  # Lignes du devis de pose : [[code du catalogue, quantité], ...]. Les prix viennent
  # uniquement du catalogue.
  def lignes_devis
    return [] unless valid?
    ml = (longueur_totale_cm / 100.0).to_d.round(2)
    n = nomenclature
    lignes = [ [ "cuisine_meubles", ml ], [ "plan_travail", ml ] ]
    lignes << [ "credence", ml ] if credence
    lignes << [ "evier_robinet", 1 ] if n[:evier] > 0
    appareils = n[:plaque] + n[:lave_vaisselle] + (hotte && n[:plaque] > 0 ? 1 : 0)
    lignes << [ "electromenager", appareils ] if appareils > 0
    lignes << [ "depose", 1 ] if depose
    lignes << [ "deplacement", 1 ]
    lignes
  end

  # Aperçu chiffré HT sans rien enregistrer : [[prestation, quantité, total_ht_cents], ...].
  def estimation
    lignes_devis.map do |code, quantite|
      p = Prestation.par_code(code)
      [ p, quantite, (quantite * p.prix_cents).round ]
    end
  end

  def estimation_ht_cents = estimation.sum { |_, _, t| t }

  def objet_devis
    dims = { "droite" => "#{a}", "L" => "#{a} × #{b}", "U" => "#{a} × #{b} × #{c}" }.fetch(forme)
    "Pose de cuisine #{FORMES.fetch(forme).split(' (').first.downcase} (#{dims} cm)"
  end

  private

  def hotte_avec_plaque
    errors.add(:hotte, "demande une plaque de cuisson") if hotte && !plaque
  end

  def lave_vaisselle_avec_evier
    errors.add(:lave_vaisselle, "se place à côté de l'évier : ajoute un évier") if lave_vaisselle && !evier
  end

  def calculer_implantation
    runs = valid? ? geometrie.map { |nom, x, y, sens, l| Run.new(nom: nom, x: x, y: y, sens: sens, longueur: l, libre: l, items: [], fin: [], coin_fin: []) } : []
    notes = []
    reserver_coins(runs)

    evier_run = nil
    if evier && runs.any?
      evier_run = runs.find { |r| r.libre >= LARGEUR_EVIER }
      if evier_run
        evier_run.items << Item.new(genre: :evier, largeur: LARGEUR_EVIER)
        evier_run.libre -= LARGEUR_EVIER
      else
        notes << "Aucun mur n'est assez long pour l'évier (#{LARGEUR_EVIER} cm)."
      end
    end

    if lave_vaisselle && evier_run
      if evier_run.libre >= LARGEUR_LAVE_VAISSELLE
        evier_run.items << Item.new(genre: :lave_vaisselle, largeur: LARGEUR_LAVE_VAISSELLE)
        evier_run.libre -= LARGEUR_LAVE_VAISSELLE
      else
        notes << "Pas assez de place pour le lave-vaisselle à côté de l'évier."
      end
    end

    plaque_run = nil
    if plaque && runs.any?
      plaque_run = runs.select { |r| r.libre >= LARGEUR_PLAQUE }.max_by(&:libre)
      if plaque_run
        plaque_run.fin << Item.new(genre: :plaque, largeur: LARGEUR_PLAQUE)
        plaque_run.libre -= LARGEUR_PLAQUE
      else
        notes << "Aucun mur n'est assez long pour la plaque de cuisson (#{LARGEUR_PLAQUE} cm)."
      end
    end

    runs.each do |run|
      largeurs, reste = self.class.decouper(run.libre)
      remplissage = largeurs.map { |w| Item.new(genre: :caisson, largeur: w) }
      remplissage << Item.new(genre: :joue, largeur: reste) if reste > 0
      if run.equal?(evier_run) && run.equal?(plaque_run) && remplissage.sum(&:largeur) < DISTANCE_MINI_EVIER_PLAQUE
        notes << "Moins de #{DISTANCE_MINI_EVIER_PLAQUE} cm entre l'évier et la plaque : prévoir plus de plan de travail entre les deux."
      end
      run.items += remplissage + run.fin + run.coin_fin
    end

    notes << "Les angles sont traités comme des retours : à vérifier sur plan avant commande." if runs.size > 1
    { runs: runs, avertissements: notes }
  end

  # Aux angles, le mur du fond reçoit un caisson d'angle : on n'y place ni évier ni plaque.
  def reserver_coins(runs)
    fond = runs.first
    return unless fond && forme.in?(%w[L U])
    fond.items << Item.new(genre: :coin, largeur: LARGEUR_COIN)
    fond.libre -= LARGEUR_COIN
    return unless forme == "U"
    fond.coin_fin << Item.new(genre: :coin, largeur: LARGEUR_COIN)
    fond.libre -= LARGEUR_COIN
  end
end
