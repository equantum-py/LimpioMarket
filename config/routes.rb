Rails.application.routes.draw do
  if Rails.configuration.active_storage.service == :market
    post "/rails/active_storage/direct_uploads", to: ->(_env) { [404, {}, []] }
  end
  devise_for :users, controllers: { registrations: "registrations" }
  root to: "home#index"
  get "admin/vista-comercial", to: "home#commercial_preview", as: :commercial_preview
  get "catalogo", to: "home#catalog", as: :catalog
  get "productos/:id", to: "home#product", as: :product
  get "comercios", to: "home#stores", as: :shops
  get "comercios/:id", to: "home#catalog", as: :shop
  get "sugerencias", to: "home#suggest"
  get "favoritos", to: "home#favorites", as: :favorites
  post "favoritos/:id", to: "home#favorite", as: :favorite
  get "carrito", to: "home#cart", as: :cart
  post "carrito", to: "home#change"
  post "confirmar", to: "home#confirm", as: :confirm
  get "healthz", to: "health#show"
  namespace :admin do
    patch "preapertura", to: "preopening#update", as: :preopening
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
      member { patch :quick_update }
      resources :variants, only: [:create, :update, :destroy]
    end
    resources :inventory, only: [:index, :update]
    resources :orders, only: [:index, :show, :update]
    resources :imports, only: [:new, :create] do
      collection { get :template }
    end
    resources :stores, only: [:index, :edit, :update]
    get "ventas", to: "sales#index", as: :sales
    get "ayuda", to: "help#index", as: :help
  end
  get "paginas/:slug", to: "pages#show", as: :public_page
  get "sitemap.xml", to: "pages#sitemap", defaults: {format: :xml}
  resources :checkouts, only: [:create]
end
