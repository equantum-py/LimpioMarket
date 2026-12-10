Rails.application.routes.draw do
  devise_for :users, controllers: { registrations: "registrations" }
  root to: "home#index"
  namespace :seller do
    resources :products, only: [:create, :update]
    resources :orders, only: [:show]
  end
  resources :checkouts, only: [:create]
end
