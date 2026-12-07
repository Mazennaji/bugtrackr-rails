require "rails_helper"

RSpec.describe "Api::V1::Profile", type: :request do
  let!(:user) { User.create!(name: "Old Name", email: "prof@example.com", password: "password123") }

  it "views and updates profile and changes password" do
    get "/api/v1/profile", headers: auth_headers(user)
    expect(response).to have_http_status(:ok)
    expect(json_body["name"]).to eq("Old Name")

    patch "/api/v1/profile", params: { name: "New Name" }, headers: auth_headers(user)
    expect(response).to have_http_status(:ok)
    expect(json_body["name"]).to eq("New Name")

    patch "/api/v1/profile/password",
          params: { current_password: "wrong", password: "newpassword", password_confirmation: "newpassword" },
          headers: auth_headers(user)
    expect(response).to have_http_status(:unauthorized)

    patch "/api/v1/profile/password",
          params: { current_password: "password123", password: "newpassword", password_confirmation: "newpassword" },
          headers: auth_headers(user)
    expect(response).to have_http_status(:ok)
    expect(user.reload.authenticate("newpassword")).to be_truthy
  end
end
