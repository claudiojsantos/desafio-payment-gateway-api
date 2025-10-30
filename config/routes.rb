Rails.application.routes.draw do
  # Sidekiq Web UI (admin only)
  # Access: http://localhost:3000/sidekiq
  require "sidekiq/web"
  mount Sidekiq::Web => "/sidekiq"

  # API v1 Routes
  # Accept: application/vnd.hospedin.billing.v1+json
  namespace :api do
    namespace :v1 do
      resources :customers, only: [ :index, :show, :create, :update ]
      resources :payment_methods, only: [ :index, :show, :create, :destroy ]
      resources :plans, only: [ :index, :show ]

      resources :charges, only: [ :index, :show, :create ] do
        member do
          post :capture
          post :refund
        end
      end

      resources :subscriptions, only: [ :index, :show, :create, :update ] do
        member do
          post :cancel
          post :reactivate
        end
      end

      resources :invoices, only: [ :index, :show ]
    end
  end

  # Webhooks - Multi-gateway support
  namespace :webhooks do
    post :pagarme, to: "webhooks#pagarme"
    post :stripe, to: "webhooks#stripe"
    post :adyen, to: "webhooks#adyen"
    post :mercadopago, to: "webhooks#mercadopago"
  end
end
