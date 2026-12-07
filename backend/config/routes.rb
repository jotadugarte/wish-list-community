# frozen_string_literal: true

Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  resource :session, only: %i[new create destroy]
  resource :signup, only: %i[new create], controller: "web_signups"
  get "confirm-email", to: "email_confirmations#show", as: :email_confirmation
  get "terms", to: "legal_pages#terms", as: :terms
  get "privacy", to: "legal_pages#privacy", as: :privacy

  namespace :member, path: "app" do
    root to: "home#show"
    resource :gift_picker, only: %i[new], controller: "gift_pickers"
    resources :link_previews, only: %i[create]
    resources :activities, only: %i[index show new create] do
      member do
        post :accept
        post :decline
      end
      resources :wishlists, only: [] do
        resources :items, only: %i[create], controller: "activity_items"
      end
    end
    resources :wishlists, only: %i[index show new create edit update destroy] do
      member do
        post :rotate_share_token
      end
      resources :shares, only: %i[create destroy], controller: "wishlist_shares"
      resources :items, only: %i[new create], controller: "items"
    end
    resources :items, only: %i[edit update destroy], controller: "items" do
      resources :reservations, only: %i[create], controller: "reservations"
      member do
        post :mark_received, to: "gifts#mark_received"
      end
    end
    resources :reservations, only: %i[index destroy update], controller: "reservations" do
      member do
        post :mark_purchased
      end
      resources :group_co_gifts, only: %i[create], controller: "group_co_gifts"
    end
    resources :group_co_gifts, only: [], controller: "group_co_gifts" do
      member do
        post :invite
      end
    end
    resources :gifts, only: [], controller: "gifts" do
      member do
        post :mark_delivered
        post :confirm_received
      end
    end
    get "shared", to: "shared#index", as: :shared
    get "friends", to: "friends#index", as: :friends
    resources :friendships, only: %i[update destroy], controller: "friendships"
    resources :notifications, only: %i[index], controller: "notifications" do
      member do
        post :mark_read
      end
    end
    get "settings", to: "settings#show", as: :settings
    post "settings/profile_photo", to: "profile_photos#create", as: :settings_profile_photo
    delete "settings/profile_photo", to: "profile_photos#destroy"
    delete "settings/account", to: "settings#destroy_account", as: :settings_account
    post "email_confirmation/resend", to: "email_confirmations#create", as: :email_confirmation_resend
    resource :notification_preferences, only: %i[show update],
             controller: "notification_preferences",
             path: "settings/notification_preferences"
  end

  namespace :admin do
    root to: "reports#index"
    resources :reports, only: %i[index show] do
      member do
        post :dismiss
        post :suspend
        post :soft_delete_user
        post :soft_delete_wishlist
      end
    end
    resources :audit_events, only: %i[index show] do
      member do
        post :revert
      end
    end
    resources :gifts, only: %i[show]
    resource :style_guide, only: :show, controller: "style_guides"
  end

  get "a/:share_token", to: "activity_links#show", as: :activity_link,
      constraints: { share_token: /[A-Za-z0-9\-_]+/ }
  get "s/:share_token", to: "secret_links#show", as: :secret_link,
      constraints: { share_token: /[A-Za-z0-9\-_]+/ }
  post "s/:share_token/items/:item_id/reservations", to: "secret_link_reservations#create", as: :secret_link_item_reservations,
      constraints: { share_token: /[A-Za-z0-9\-_]+/ }
  patch "s/:share_token/reservations/:id", to: "secret_link_reservations#update", as: :secret_link_reservation,
      constraints: { share_token: /[A-Za-z0-9\-_]+/ }
  delete "s/:share_token/reservations/:id", to: "secret_link_reservations#destroy",
      constraints: { share_token: /[A-Za-z0-9\-_]+/ }
  post "s/:share_token/reservations/:reservation_id/mark_purchased", to: "secret_link_gifts#mark_purchased",
      as: :secret_link_mark_purchased, constraints: { share_token: /[A-Za-z0-9\-_]+/ }
  post "s/:share_token/gifts/:id/mark_delivered", to: "secret_link_gifts#mark_delivered",
      as: :secret_link_mark_delivered, constraints: { share_token: /[A-Za-z0-9\-_]+/ }
  post "s/:share_token/gifts/:id/confirm_received", to: "secret_link_gifts#confirm_received",
      as: :secret_link_confirm_received, constraints: { share_token: /[A-Za-z0-9\-_]+/ }
  post "s/:share_token/items/:item_id/mark_received", to: "secret_link_gifts#mark_received",
      as: :secret_link_mark_received, constraints: { share_token: /[A-Za-z0-9\-_]+/ }
  post "s/:share_token/report", to: "secret_link_reports#create", as: :secret_link_report,
      constraints: { share_token: /[A-Za-z0-9\-_]+/ }

  namespace :api do
    namespace :v1 do
      resource :session, only: %i[create update destroy]
      resource :signup, only: %i[create]
      resource :passwords, only: %i[create]
      post "email_confirmation/resend", to: "email_confirmations#create"
      resource :account, only: %i[destroy] do
        post :restore
      end
      get "me" => "profiles#show"
      post "me/profile_photo" => "profile_photos#create"
      delete "me/profile_photo" => "profile_photos#destroy"
      get "events_home" => "events_home#show"
      get "users/search" => "users#search", as: :search_users
      get "users/:username/wishlists" => "user_wishlists#index", as: :user_wishlists
      get "users/:username" => "users#show", as: :user
      resources :friendships, only: %i[index create update destroy]
      resources :reports, only: %i[create]
      resources :user_blocks, only: %i[create]
      resources :wishlists, only: %i[index create show update destroy] do
        member do
          post :restore
        end
        post "share_token/rotate", to: "wishlists#rotate_share_token", on: :member
        resources :shares, only: %i[create destroy], controller: "wishlist_shares"
        resources :items, only: %i[index create], controller: "items"
        patch "items/reorder", to: "items#reorder"
      end
      resources :items, only: %i[show update destroy] do
        member do
          post :restore
          delete "images/:image_id", action: :destroy_image
        end
        resources :reservations, only: %i[create], controller: "reservations"
        post "mark_received", to: "item_gifts#create"
      end
      resources :reservations, only: %i[update destroy] do
        post "mark_purchased", to: "reservation_gifts#create"
      end
      resources :gifts, only: [] do
        member do
          post :mark_delivered
          post :confirm_received
        end
      end
      get "my_reservations" => "my_reservations#index"
      post "reservations/:reservation_id/group_co_gifts", to: "group_co_gifts#create"
      get "group_co_gifts/:id", to: "group_co_gifts#show"
      post "group_co_gifts/:id/invite", to: "group_co_gifts#invite"
      post "group_co_gifts/:id/authorize_invite", to: "group_co_gifts#authorize_invite"
      post "group_co_gifts/:id/leave", to: "group_co_gifts#leave"
      post "group_co_gifts/:id/remove", to: "group_co_gifts#remove"
      post "group_co_gift_memberships/:membership_id/accept", to: "group_co_gifts#accept"
      post "group_co_gift_memberships/:membership_id/decline", to: "group_co_gifts#decline"

      resource :notification_preferences, only: %i[show update]
      resources :notifications, only: %i[index] do
        member do
          post :mark_read
        end
      end
      resources :link_previews, only: %i[create]
      get "shared_wishlists" => "shared_wishlists#index"
      resources :activities, only: %i[index create show] do
        member do
          post :draw
          post :arrancar
          post :blind_bridge
          post :full_redraw
          post :cancel
          post :transfer
          get :my_assignment
          patch :reservation_limit
          post "participants", action: :invite
          post "participants/accept", action: :accept
          post "participants/decline", action: :decline
          delete "participants/me", action: :leave
          post "exclusions", action: :add_exclusion
          post "co_organizers", action: :appoint_co_organizer
        end
        resources :wishlists, only: %i[index show], controller: "activity_wishlists" do
          resources :items, only: %i[index create], controller: "activity_items"
        end
        resources :items, only: %i[update destroy], controller: "activity_items"
      end
    end
  end

  root to: "root#show"
end
