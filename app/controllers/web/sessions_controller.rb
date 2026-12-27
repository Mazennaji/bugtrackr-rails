class Web::SessionsController < Web::BaseController
  skip_before_action :require_login!, :load_sidebar_context

  def new
    redirect_to root_path if current_user
  end

  def create
    user = User.find_by(email: params[:email].to_s.downcase.strip)
    if user&.authenticate(params[:password])
      if user.banned?
        flash.now[:alert] = "Your account has been banned."
        return render :new, status: :forbidden
      end

      session[:user_id] = user.id
      session[:remember_me] = params[:remember_me] == "1"
      redirect_to root_path, notice: "Welcome back, #{user.name}!"
    else
      flash.now[:alert] = "Invalid email or password."
      render :new, status: :unauthorized
    end
  end

  def register
    redirect_to root_path if session[:user_id]
  end

  def create_registration
    user = User.new(
      name: params[:name],
      email: params[:email],
      password: params[:password],
      password_confirmation: params[:password_confirmation]
    )

    if user.save
      if params[:team_name].present?
        team = Team.create!(name: params[:team_name].strip, owner: user)
        TeamMember.create!(team: team, user: user, role: "owner")
        project = team.projects.create!(name: "Main Project", description: "Default workspace")
        [ "To Do", "In Progress", "Done" ].each_with_index { |n, idx| project.columns.create!(name: n, position: idx + 1) }
        session[:team_id] = team.id
        session[:project_id] = project.id
      end
      session[:user_id] = user.id
      redirect_to root_path, notice: "Account created! Welcome to BugTrackr."
    else
      flash.now[:alert] = user.errors.full_messages.to_sentence
      render :register, status: :unprocessable_entity
    end
  end

  def forgot_password
    redirect_to root_path if current_user
  end

  def send_reset_link
    user = User.find_by(email: params[:email].to_s.downcase.strip)
    if user
      token = user.generate_token_for(:password_reset)
      @dev_reset_url = web_reset_password_path(token: token) unless Rails.env.production?
    end
    flash.now[:notice] = "If an account exists for that email, a password reset link has been prepared."
    render :forgot_password
  end

  def reset_password
    @token = params[:token].to_s
    user = User.find_by_token_for(:password_reset, @token)
    return if user

    redirect_to web_forgot_password_path, alert: "Reset link is invalid or expired. Please request a new one."
  end

  def update_password_reset
    @token = params[:token].to_s
    user = User.find_by_token_for(:password_reset, @token)
    unless user
      return redirect_to web_forgot_password_path, alert: "Reset link is invalid or expired."
    end

    if user.update(password: params[:password], password_confirmation: params[:password_confirmation])
      redirect_to web_login_path, notice: "Password updated! Please sign in with your new password."
    else
      flash.now[:alert] = user.errors.full_messages.to_sentence
      render :reset_password, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to web_login_path, notice: "Signed out."
  end
end
