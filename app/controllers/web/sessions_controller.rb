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
      session[:user_id] = user.id
      redirect_to root_path, notice: "Account created! Welcome to BugTrackr."
    else
      flash.now[:alert] = user.errors.full_messages.to_sentence
      render :register, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to web_login_path, notice: "Signed out."
  end
end
