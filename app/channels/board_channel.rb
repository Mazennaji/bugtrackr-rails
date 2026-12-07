class BoardChannel < ApplicationCable::Channel
  def subscribed
    project = Project.joins(team: :team_members)
                     .find_by(id: params[:project_id], team_members: { user_id: current_user.id })

    if project
      stream_from "board_#{project.id}"
    else
      reject
    end
  end

  def unsubscribed
    stop_all_streams
  end
end
