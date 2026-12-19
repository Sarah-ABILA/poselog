class ReservesController < ApplicationController
  def create
    @logement = Logement.find(params[:logement_id])
    attributs = params.expect(reserve: %i[description gravite categorie photo])
    reserve = @logement.reserves.new(attributs.slice(:description, :photo))

    # Sans description mais avec une photo, l'IA décrit le défaut à partir de la photo.
    # Dans tous les cas elle ne fait que proposer : la personne peut imposer catégorie et gravité.
    depuis_photo = reserve.description.blank? && attributs[:photo].present?
    begin
      proposition = depuis_photo ? ReserveClassifier.depuis_photo(attributs[:photo]) : ReserveClassifier.call(reserve.description)
    rescue ReserveClassifier::PhotoIllisible => e
      return redirect_to @logement, alert: e.message
    end
    reserve.description = proposition.resume if depuis_photo
    reserve.categorie = attributs[:categorie].presence || proposition.categorie
    reserve.gravite = attributs[:gravite].presence || proposition.gravite
    reserve.resume_ia = proposition.resume

    if reserve.save
      suite = depuis_photo ? " Description proposée par l'IA à partir de la photo : relis-la." : ""
      redirect_to @logement, notice: "Réserve enregistrée (#{Reserve::GRAVITES[reserve.gravite].downcase}).#{suite}"
    else
      redirect_to @logement, alert: reserve.errors.full_messages.to_sentence
    end
  end

  def lever
    reserve = Reserve.find(params[:id])
    reserve.update!(statut: "levee")
    redirect_to reserve.logement, notice: "Réserve levée."
  end
end
