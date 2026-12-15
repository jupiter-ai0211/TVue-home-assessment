Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]

  root "home#show"

  get "schedule" => "schedules#show", as: :schedule
  get "availability" => "availabilities#show", as: :availability
  get "my/jobs" => "my_jobs#index", as: :my_jobs
  get "overview" => "overviews#show", as: :overview

  resources :customers
  resources :jobs, except: :destroy do
    resource :status, only: :update, module: :jobs
  end
  resources :users, path: "team", except: %i[show destroy]

  # Read-only page a customer can open from a text message, no login.
  get "a/:token" => "appointments#show", as: :appointment

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
end
