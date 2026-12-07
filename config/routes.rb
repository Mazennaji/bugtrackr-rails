Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"
  mount ActionCable.server => "/cable"

  namespace :api do
    namespace :v1 do
      post "auth/register", to: "auth#register"
      post "auth/login",    to: "auth#login"
      post "auth/refresh",  to: "auth#refresh"

      get "profile", to: "profile#show"
      patch "profile", to: "profile#update"
      patch "profile/password", to: "profile#update_password"
      get "search", to: "search#index"
      post "invitations/:token/accept", to: "team_invitations#accept"

      resources :bookmarks, only: [ :index, :create, :destroy ]

      resources :notifications, only: [ :index ] do
        collection do
          get :unread
          patch :mark_all_read
        end
        member do
          patch :mark_read
        end
      end

      namespace :admin do
        get "dashboard", to: "dashboard#index"
        resources :users, only: [ :index, :show, :destroy ] do
          member do
            patch :ban
            patch :unban
            patch :make_admin
          end
        end
      end

      resources :teams do
        resources :team_members, only: [ :index, :create, :update, :destroy ]
        resources :invitations, controller: "team_invitations", only: [ :index, :create, :destroy ]
        resources :projects do
          member do
            get :board
          end
          get :analytics, to: "project_analytics#show"
          get :export, to: "project_exports#show"
          resources :columns, only: [ :index, :create, :update, :destroy ]
          resources :labels, only: [ :index, :create, :update, :destroy ]
          resources :issue_templates, only: [ :index, :create, :update, :destroy ]
          resources :saved_filters, only: [ :index, :create, :update, :destroy ]
          resources :webhooks, only: [ :index, :create, :update, :destroy ]
          resources :sprints do
            member do
              patch :start
              patch :complete
            end
          end
          resources :issues do
            collection do
              post :bulk
            end
            member do
              patch :move
              post :clone
            end
            resources :comments, only: [ :index, :create, :destroy ] do
              resources :reactions, controller: "comment_reactions", only: [ :index, :create, :destroy ]
            end
            resources :attachments, only: [ :index, :create, :destroy ]
            resources :labels, controller: "issue_labels", only: [ :index, :create, :destroy ]
            resources :activities, only: [ :index ]
            resources :dependencies, controller: "issue_dependencies", only: [ :index, :create, :destroy ]
            resources :watchers, only: [ :index, :create ] do
              collection do
                delete :destroy
              end
            end
            resources :worklogs, only: [ :index, :create, :destroy ]
            resources :subtasks, only: [ :index, :create, :update, :destroy ] do
              member do
                patch :toggle
              end
            end
          end
        end
      end
    end
  end
end
