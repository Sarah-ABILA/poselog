class LogementsController < ApplicationController
  def show
    @logement = Logement.includes(:taches, :reserves).find(params[:id])
    @reserve = Reserve.new
  end

  def new
    @chantier = Chantier.find(params[:chantier_id])
    @logement = @chantier.logements.new
  end

  def create
    @chantier = Chantier.find(params[:chantier_id])
    @logement = @chantier.logements.new(params.expect(logement: %i[reference etage]))
    if @logement.save
      redirect_to @logement, notice: "Logement ajouté avec sa checklist de pose."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    logement = Logement.find(params[:id])
    chantier = logement.chantier
    logement.destroy
    redirect_to chantier, notice: "Logement supprimé."
  end

  # Procès-verbal de réception, imprimable.
  def pv
    @logement = Logement.includes(:taches, :reserves, :chantier).find(params[:id])
    render layout: "pv"
  end
end
