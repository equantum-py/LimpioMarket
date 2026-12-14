Rails.application.routes.draw do
  devise_for :users, controllers: { registrations: "registrations" }
  root to: "home#index"
  get "healthz", to: "health#show"
  namespace :admin do
    root to: "dashboard#index"
    resources :stores, only: [:index, :new, :create, :show, :edit, :update]
    resources :users, only: [:index, :edit, :update]
    resources :categories, only: [:index, :create, :edit, :update, :destroy]
    resources :products, only: [:index]
    resources :inventory, only: [:index]
    resources :contents, only: [:index, :new, :create, :edit, :update]
    resources :media_assets, only: [:index, :new, :create, :show, :edit, :update, :destroy]
    resources :pages
    resources :home_sections do
      collection { patch :reorder }
      member { patch :move }
    end
    resources :banners do
      collection { patch :reorder }
      member do
        post :duplicate
        patch :move
      end
    end
  end
  namespace :seller do
    root to: "dashboard#index"
    resources :products, except: [:show] do
      resources :variants, only: [:create, :update, :destroy]
    end
    resources :inventory, only: [:index, :update]
    resources :orders, only: [:index, :show, :update]
  end
  get "paginas/:slug", to: "pages#show", as: :public_page
  get "sitemap.xml", to: "pages#sitemap", defaults: { format: :xml }
  resources :checkouts, only: [:create]
end
