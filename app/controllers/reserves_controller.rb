class ReservesController < ApplicationController
  def create
    @logement = Logement.find(params[:logement_id])
    attributs = params.expect(reserve: %i[description gravite categorie photo])
    reserve = @logement.reserves.new(attributs.slice(:description, :photo))

    # L'IA propose la catégorie et la gravité ; la personne peut les imposer.
    proposition = ReserveClassifier.call(reserve.description)
    reserve.categorie = attributs[:categorie].presence || proposition.categorie
    reserve.gravite = attributs[:gravite].presence || proposition.gravite
    reserve.resume_ia = proposition.resume

    if reserve.save
      redirect_to @logement, notice: "Réserve enregistrée (#{Reserve::GRAVITES[reserve.gravite].downcase})."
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
