class ApiSnippetGenerator
  ALLOWED_TTLS = [ 1, 24, 168 ].freeze

  def initialize(user:, team:, project:, base_url:, ttl_hours: 24)
    @user = user
    @team = team
    @project = project
    @base_url = base_url.to_s.chomp("/")
    @ttl_hours = ALLOWED_TTLS.include?(ttl_hours.to_i) ? ttl_hours.to_i : 24
  end

  def call
    expires_at = @ttl_hours.hours.from_now
    token = JsonWebToken.encode({ user_id: @user.id }, expires_at)
    masked = "#{token[0, 18]}...#{token[-10, 10]}"

    team_id = @team&.id || 1
    project_id = @project&.id || 1
    entry_col_id = @project&.columns&.order(:position)&.first&.id || 1

    {
      ttl_hours: @ttl_hours,
      expires_at: expires_at,
      token: token,
      masked_token: masked,
      snippets: build_snippets(token, team_id, project_id, entry_col_id)
    }
  end

  private

  def build_snippets(token, team_id, project_id, col_id)
    [
      {
        title: "Fetch Kanban Board Snapshot",
        method: "GET",
        endpoint: "/api/v1/teams/#{team_id}/projects/#{project_id}/board",
        curl: <<~CMD.strip
          curl -s "#{@base_url}/api/v1/teams/#{team_id}/projects/#{project_id}/board" \\
            -H "Authorization: Bearer #{token}"
        CMD
      },
      {
        title: "List Project Issues",
        method: "GET",
        endpoint: "/api/v1/teams/#{team_id}/projects/#{project_id}/issues",
        curl: <<~CMD.strip
          curl -s "#{@base_url}/api/v1/teams/#{team_id}/projects/#{project_id}/issues" \\
            -H "Authorization: Bearer #{token}"
        CMD
      },
      {
        title: "Create New Issue via REST API",
        method: "POST",
        endpoint: "/api/v1/teams/#{team_id}/projects/#{project_id}/issues",
        curl: <<~CMD.strip
          curl -s -X POST "#{@base_url}/api/v1/teams/#{team_id}/projects/#{project_id}/issues" \\
            -H "Authorization: Bearer #{token}" \\
            -H "Content-Type: application/json" \\
            -d '{"column_id":#{col_id},"title":"Automated API Issue","priority":"high"}'
        CMD
      },
      {
        title: "Cross-Team Search",
        method: "GET",
        endpoint: "/api/v1/search?q=bug",
        curl: <<~CMD.strip
          curl -s "#{@base_url}/api/v1/search?q=bug" \\
            -H "Authorization: Bearer #{token}"
        CMD
      },
      {
        title: "Export Full Project JSON",
        method: "GET",
        endpoint: "/api/v1/teams/#{team_id}/projects/#{project_id}/export",
        curl: <<~CMD.strip
          curl -s "#{@base_url}/api/v1/teams/#{team_id}/projects/#{project_id}/export" \\
            -H "Authorization: Bearer #{token}"
        CMD
      }
    ]
  end
end
