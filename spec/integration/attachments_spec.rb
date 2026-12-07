require "swagger_helper"

RSpec.describe "Attachments API", type: :request do
  path "/api/v1/teams/{team_id}/projects/{project_id}/issues/{issue_id}/attachments" do
    parameter name: :team_id, in: :path, type: :integer
    parameter name: :project_id, in: :path, type: :integer
    parameter name: :issue_id, in: :path, type: :integer

    get "List attachments for an issue" do
      tags "Attachments"
      produces "application/json"
      security [ { bearerAuth: [] } ]

      response "200", "attachments listed" do
        run_test!
      end
    end

    post "Upload file attachment(s) to an issue" do
      tags "Attachments"
      consumes "multipart/form-data"
      produces "application/json"
      security [ { bearerAuth: [] } ]

      parameter name: :file, in: :formData, type: :file, required: true, description: "File to attach (max 10MB)"

      response "201", "attachment uploaded" do
        run_test!
      end

      response "422", "invalid or missing file" do
        run_test!
      end
    end
  end

  path "/api/v1/teams/{team_id}/projects/{project_id}/issues/{issue_id}/attachments/{id}" do
    parameter name: :team_id, in: :path, type: :integer
    parameter name: :project_id, in: :path, type: :integer
    parameter name: :issue_id, in: :path, type: :integer
    parameter name: :id, in: :path, type: :integer

    delete "Delete an attachment" do
      tags "Attachments"
      produces "application/json"
      security [ { bearerAuth: [] } ]

      response "200", "attachment deleted" do
        run_test!
      end

      response "404", "attachment not found" do
        run_test!
      end
    end
  end
end
