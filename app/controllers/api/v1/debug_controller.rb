class Api::V1::DebugController < ApplicationController
  def echo
    render json: {
      authenticated_user_id: current_user.id,
      email: current_user.email,
      method: request.method,
      echo: params.except(:controller, :action, :debug).to_unsafe_h,
      timestamp: Time.current.iso8601
    }
  end
end
