require "rails_helper"

RSpec.describe "Api::V1::Admin", type: :request do
  let!(:admin) { User.create!(name: "Admin", email: "admin@example.com", password: "password123", admin: true) }
  let!(:regular_user) { User.create!(name: "Regular", email: "user@example.com", password: "password123") }

  it "forbids non-admin users from accessing admin endpoints" do
    get "/api/v1/admin/dashboard", headers: auth_headers(regular_user)
    expect(response).to have_http_status(:forbidden)
  end

  it "returns dashboard stats for admins" do
    get "/api/v1/admin/dashboard", headers: auth_headers(admin)
    expect(response).to have_http_status(:ok)
    expect(json_body.dig("stats", "total_users")).to eq(2)
  end

  it "allows admins to ban and unban users and exposes banned field" do
    patch "/api/v1/admin/users/#{regular_user.id}/ban", headers: auth_headers(admin)
    expect(response).to have_http_status(:ok)

    get "/api/v1/admin/users/#{regular_user.id}", headers: auth_headers(admin)
    expect(response).to have_http_status(:ok)
    expect(json_body["banned"]).to be(true)

    patch "/api/v1/admin/users/#{regular_user.id}/unban", headers: auth_headers(admin)
    expect(response).to have_http_status(:ok)
    expect(regular_user.reload.banned).to be(false)
  end
end
