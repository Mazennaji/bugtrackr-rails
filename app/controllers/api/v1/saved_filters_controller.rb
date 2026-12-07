class Api::V1::SavedFiltersController < ApplicationController
  include TeamAuthorizable

  before_action :set_project
  before_action :set_filter, only: [ :update, :destroy ]

  def index
    render json: @project.saved_filters.visible_to(current_user).order(:name)
  end

  def create
    filter = @project.saved_filters.create!(
      user: current_user,
      name: params[:name],
      query_params: filter_query_params,
      shared: ActiveModel::Type::Boolean.new.cast(params[:shared]) || false
    )
    render json: filter, status: :created
  end

  def update
    authorize_filter_owner!
    @filter.update!(
      name: params[:name] || @filter.name,
      query_params: params.key?(:query_params) ? filter_query_params : @filter.query_params,
      shared: params.key?(:shared) ? ActiveModel::Type::Boolean.new.cast(params[:shared]) : @filter.shared
    )
    render json: @filter
  end

  def destroy
    authorize_filter_owner!
    @filter.destroy
    render json: { message: "Saved filter deleted" }
  end

  private

  def set_project
    @team = current_user.teams.find(params[:team_id])
    @project = @team.projects.find(params[:project_id])
  end

  def set_filter
    @filter = @project.saved_filters.find(params[:id])
  end

  def authorize_filter_owner!
    can_moderate = %w[owner manager].include?(current_team_member(@team)&.role)
    return if @filter.user == current_user || can_moderate

    raise ExceptionHandler::ForbiddenError, "Not authorized to modify this saved filter"
  end

  def filter_query_params
    raw = params[:query_params]
    return {} unless raw.is_a?(ActionController::Parameters) || raw.is_a?(Hash)

    raw.respond_to?(:to_unsafe_h) ? raw.to_unsafe_h : raw
  end
end
