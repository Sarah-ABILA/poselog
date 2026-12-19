# Vue en volume (projection isométrique) d'une ConfigurationCuisine, en SVG pur : aucune
# bibliothèque, aucun JavaScript. Chaque pièce de l'implantation devient une boîte
# de 90 cm de haut (caisson + plan de travail) ; la hotte est une boîte suspendue.
# Caméra fixe : on regarde l'intérieur de la pièce depuis l'avant-droit.
class VueIsometrique
  COS = Math.cos(Math::PI / 6)
  SIN = 0.5
  HAUTEUR_CAISSON = 90
  HOTTE = { z0: 150, z1: 190, profondeur: 50 }.freeze
  MUR_HAUTEUR = 200
  MARGE = 30

  Boite = Struct.new(:genre, :largeur, :x, :y, :w, :h, :z0, :z1, keyword_init: true) do
    def centre_profondeur = x + w / 2.0 + y + h / 2.0
  end

  def initialize(configuration)
    @cfg = configuration
  end

  # Projette un point (x, y, z) en cm vers l'écran : x vers le bas-droite, y vers le bas-gauche.
  def self.projeter(x, y, z)
    [ ((x - y) * COS).round(2), ((x + y) * SIN - z).round(2) ]
  end

  # Les boîtes à dessiner, de la plus éloignée à la plus proche (algorithme du peintre).
  def boites
    @boites ||= begin
      meubles = @cfg.runs.flat_map do |run|
        run.rectangles.map { |x, y, w, h, item| Boite.new(genre: item.genre, largeur: item.largeur, x: x, y: y, w: w, h: h, z0: 0, z1: HAUTEUR_CAISSON) }
      end
      meubles.sort_by!(&:centre_profondeur)
      meubles + hottes
    end
  end

  # Les trois faces visibles d'une boîte : [[nom, [[sx, sy], ...]], ...]
  def faces(boite)
    x, y, w, h, z0, z1 = boite.x, boite.y, boite.w, boite.h, boite.z0, boite.z1
    [
      [ :side, [ [ x + w, y, z0 ], [ x + w, y + h, z0 ], [ x + w, y + h, z1 ], [ x + w, y, z1 ] ] ],
      [ :front, [ [ x, y + h, z0 ], [ x + w, y + h, z0 ], [ x + w, y + h, z1 ], [ x, y + h, z1 ] ] ],
      [ :top, [ [ x, y, z1 ], [ x + w, y, z1 ], [ x + w, y + h, z1 ], [ x, y + h, z1 ] ] ]
    ].map { |nom, pts| [ nom, pts.map { |p| self.class.projeter(*p) } ] }
  end

  # Détails posés sur le dessus : cuve de l'évier, feux de la plaque. [[classe, points], ...]
  def decors(boite)
    z = boite.z1
    case boite.genre
    when :evier
      [ [ "cuve", rectangle_sur_dessus(boite, 10, 10, boite.w - 20, boite.h - 20, z) ] ]
    when :plaque
      feu = ->(dx, dy) { [ "feu", rectangle_sur_dessus(boite, dx, dy, (boite.w - 24) / 2.0, (boite.h - 24) / 2.0, z) ] }
      [ feu.(8, 8), feu.(boite.w / 2.0 + 4, 8), feu.(8, boite.h / 2.0 + 4), feu.(boite.w / 2.0 + 4, boite.h / 2.0 + 4) ]
    else
      []
    end
  end

  # Les murs visibles derrière les meubles : le fond, et le mur de gauche pour L et U.
  # (Le mur de droite est entre la caméra et la pièce : on ne le dessine pas.)
  def murs
    return [] if vide?
    murs = [ [ :fond, [ [ 0, 0, 0 ], [ @cfg.a, 0, 0 ], [ @cfg.a, 0, MUR_HAUTEUR ], [ 0, 0, MUR_HAUTEUR ] ] ] ]
    murs << [ :gauche, [ [ 0, 0, 0 ], [ 0, @cfg.b, 0 ], [ 0, @cfg.b, MUR_HAUTEUR ], [ 0, 0, MUR_HAUTEUR ] ] ] if @cfg.forme.in?(%w[L U])
    murs.map { |nom, pts| [ nom, pts.map { |p| self.class.projeter(*p) } ] }
  end

  def viewbox
    points = boites.flat_map { |b| faces(b).flat_map(&:last) } + murs.flat_map(&:last)
    return "0 0 100 100" if points.empty?
    xs, ys = points.map(&:first), points.map(&:last)
    x0, y0 = xs.min - MARGE, ys.min - MARGE
    "#{x0.round} #{y0.round} #{(xs.max - xs.min + 2 * MARGE).round} #{(ys.max - ys.min + 2 * MARGE).round}"
  end

  def vide? = boites.empty?

  private

  def rectangle_sur_dessus(boite, dx, dy, largeur, hauteur, z)
    x, y = boite.x + dx, boite.y + dy
    [ [ x, y ], [ x + largeur, y ], [ x + largeur, y + hauteur ], [ x, y + hauteur ] ].map { |px, py| self.class.projeter(px, py, z) }
  end

  # La hotte est collée au mur derrière chaque plaque, juste au-dessus.
  def hottes
    return [] unless @cfg.hotte
    @cfg.runs.flat_map do |run|
      run.rectangles.filter_map do |x, y, w, h, item|
        next unless item.genre == :plaque
        mur_x, mur_y, largeur, profondeur =
          case run.nom
          when "Mur du fond" then [ x, 0, w, HOTTE[:profondeur] ]
          when "Retour gauche" then [ 0, y, HOTTE[:profondeur], h ]
          else [ @cfg.a - HOTTE[:profondeur], y, HOTTE[:profondeur], h ]
          end
        Boite.new(genre: :hotte, largeur: item.largeur, x: mur_x, y: mur_y, w: largeur, h: profondeur, z0: HOTTE[:z0], z1: HOTTE[:z1])
      end
    end
  end
end
