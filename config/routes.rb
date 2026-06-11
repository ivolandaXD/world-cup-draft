Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#index"

  resources :rooms, param: :code, only: [ :new, :create, :show ] do
    collection do
      get :join
      post :join, action: :join_create
    end

    member do
      post :start
      get :formation
      post :formation, action: :select_formation
      get :draft, to: "drafts#show"
      post "draft/start", to: "drafts#start"
      post "draft/pick", to: "drafts#pick"
      get :teams, to: "teams#index"
      get :tournament, to: "tournaments#show"
      post "tournament/start", to: "tournaments#start"
      post "tournament/advance", to: "tournaments#advance"
      get :result, to: "results#room_result"
    end
  end

  get "/results/:slug", to: "results#show", as: :public_result
end
