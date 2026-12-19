class TachesController < ApplicationController
  def basculer
    tache = Tache.find(params[:id])
    tache.basculer!
    redirect_to tache.logement
  end
end
