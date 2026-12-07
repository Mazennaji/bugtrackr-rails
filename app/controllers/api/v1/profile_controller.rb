class Api::V1::ProfileController < ApplicationController
  def show
    render json: profile_json(current_user)
  end

  def update
    current_user.update!(profile_params)
    render json: profile_json(current_user)
  end

  def update_password
    unless current_user.authenticate(params[:current_password])
      raise ExceptionHandler::AuthenticationError, "Current password is incorrect"
    end

    current_user.update!(
      password: params[:password],
      password_confirmation: params[:password_confirmation]
    )
    render json: { message: "Password updated successfully" }
  end

  private

  def profile_params
    params.permit(:name, :email)
  end

  def profile_json(user)
    {
      id: user.id,
      name: user.name,
      email: user.email,
      admin: user.admin,
      teams_count: user.teams.count,
      bookmarks_count: user.bookmarks.count,
      created_at: user.created_at
    }
  end
end
