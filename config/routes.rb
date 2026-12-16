Rails.application.routes.draw do
  devise_for :users, path: "auth", skip: [ :registrations ], controllers: { omniauth_callbacks: "users/omniauth_callbacks" }
  # Google One Tap posts the ID token of the account the visitor picked here.
  post "auth/google_one_tap", to: "users/google_one_tap#create", as: :google_one_tap

  # Background jobs dashboard. Only super admins see it; it's checked against the real user, even while impersonating.
  authenticate :user, ->(user) { user.super_admin? } do
    mount MissionControl::Jobs::Engine, at: "/jobs"
  end
  resources :users do
    member do
      patch :lock
      patch :unlock
      post :resend_invitation
      post :impersonate
      get  :history
      get  :card
    end
    resources :avatar_direct_uploads, only: :create
  end
  post "stop_impersonating", to: "users#stop_impersonating", as: :stop_impersonating
  resources :guards do
    member do
      post :close
      get  :history
      get  :preview
    end
  end
  resources :guard_info, only: %i[ new create show ]
  resources :guard_setups do
    member do
      patch :move_guardian
    end
  end
  resources :priest_setups

  concern :commentable do
    resources :comments, only: %i[ show create edit update destroy ] do
      post :read, on: :member
      # Toggles the current user's reaction with the given emoji.
      resources :reactions, only: :create, controller: "comment_reactions"
    end
  end

  resources :services, concerns: :commentable do
    get :duplicates, on: :collection
    get :mentionable_users, on: :collection
    member do
      get   :pdf
      get   :history
      get   :mentionable_users
      post  :complete
      patch :move
    end
  end
  resources :mentions, only: :index do
    post :read_all, on: :collection
  end
  resource :push_subscription, only: %i[create destroy]
  # API tokens users create for themselves, e.g. to call the JSON API from Postman.
  resources :personal_access_tokens, path: "api_tokens", only: %i[index create destroy]
  resources :health_facilities
  resources :churches
  resource :current_headquarter, only: :update
  resources :headquarters do
    resources :contact_directories, except: :index
  end

  namespace :doc do
    resources :headquarters, only: %i[ index show ]
  end
  get "sedes", to: "doc/headquarters#index", as: :sedes
  get "sedes/:id", to: "doc/headquarters#show", as: :sede
  get "asamblea2026", to: "doc/asamblea#index", as: :asamblea2026
  get "federacion", to: "doc/federacion#index", as: :federacion
  get "privacidad", to: "doc/privacidad#index", as: :privacidad
  get "terminos", to: "doc/terminos#index", as: :terminos
  get "api/docs", to: "doc/api#index", as: :api_docs
  get "api/openapi.json", to: "doc/api#spec", as: :api_spec, format: false, defaults: { format: :json }

  # JSON API for the React front end (ssn-front). See Api::V1::BaseController.
  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      resource :session, only: %i[ create destroy ] do
        post :google
      end
      resource :me, only: :show, controller: "me"
      resources :headquarters, only: :index
      resources :guards, only: %i[ index show ]
      resources :guard_setups, only: %i[ index show ]
      resources :services, only: %i[ index show create update destroy ]
      resources :churches, only: :index
      resources :health_facilities, only: :index
      resources :users, only: %i[ index show ], constraints: { id: /\d+/ } do
        get ":role", action: :roles, on: :collection, constraints: { role: Regexp.new(User.roles.keys.join("|")) }
      end
    end
  end

  get "sitemap.xml", to: "sitemaps#index", as: :sitemap, defaults: { format: "xml" }
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#index"
end
