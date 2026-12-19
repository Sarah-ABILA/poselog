Rails.application.routes.draw do
  root "chantiers#index"

  resources :chantiers, only: %i[index show new create destroy] do
    resources :logements, only: %i[new create]
  end

  resources :logements, only: %i[show destroy] do
    get :pv, on: :member
    resources :reserves, only: :create
  end

  resources :taches, only: [] do
    patch :basculer, on: :member
  end

  resources :reserves, only: [] do
    patch :lever, on: :member
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
