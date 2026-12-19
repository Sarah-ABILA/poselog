class Tache < ApplicationRecord
  belongs_to :logement
  validates :libelle, presence: true
  validates :categorie, inclusion: { in: Logement::CATEGORIES.keys }

  def basculer!
    update!(fait: !fait, fait_le: fait ? nil : Time.current)
  end
end
