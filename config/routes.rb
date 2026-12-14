Rails.application.routes.draw do
  devise_for :users, controllers: { registrations: "registrations" }
  root to: "home#index"
  namespace :admin do
    root to: "dashboard#index"
    resources :stores, only: [:index, :new, :create, :show, :edit, :update]
    resources :users, only: [:index, :edit, :update]
  end
  namespace :seller do
    root to: "dashboard#index"
    resources :products, only: [:create, :update]
    resources :orders, only: [:show]
  end
  resources :checkouts, only: [:create]
end
