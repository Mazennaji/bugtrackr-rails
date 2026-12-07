require "rails_helper"

RSpec.describe "Api::V1::Auth", type: :request do
  describe "POST /api/v1/auth/register" do
    it "registers a user and returns a JWT token" do
      post "/api/v1/auth/register", params: {
        name: "Jane Doe",
        email: "jane@example.com",
        password: "password123",
        password_confirmation: "password123"
      }

      expect(response).to have_http_status(:created)
      expect(json_body["token"]).to be_present
      expect(json_body.dig("user", "email")).to eq("jane@example.com")
    end
  end

  describe "POST /api/v1/auth/login" do
    let!(:user) { User.create!(name: "Jane", email: "jane@example.com", password: "password123") }

    it "authenticates valid credentials" do
      post "/api/v1/auth/login", params: { email: "JANE@example.com", password: "password123" }

      expect(response).to have_http_status(:ok)
      expect(json_body["token"]).to be_present
    end

    it "rejects invalid credentials" do
      post "/api/v1/auth/login", params: { email: "jane@example.com", password: "wrong" }

      expect(response).to have_http_status(:unauthorized)
    end

    it "blocks banned users from logging in" do
      user.update!(banned: true)
      post "/api/v1/auth/login", params: { email: "jane@example.com", password: "password123" }

      expect(response).to have_http_status(:forbidden)
      expect(json_body["error"]).to include("banned")
    end
  end

  describe "POST /api/v1/auth/refresh" do
    let!(:user) { User.create!(name: "Jane", email: "jane@example.com", password: "password123") }

    it "issues a new JWT token for an authenticated user" do
      post "/api/v1/auth/refresh", headers: auth_headers(user)

      expect(response).to have_http_status(:ok)
      expect(json_body["token"]).to be_present
    end
  end
end
