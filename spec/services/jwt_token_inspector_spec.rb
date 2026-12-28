require "rails_helper"

RSpec.describe JwtTokenInspector do
  it "decodes valid JWT tokens and rejects invalid ones" do
    token = JsonWebToken.encode({ user_id: 42 }, 1.hour.from_now)
    valid_res = described_class.new(token: token).call
    expect(valid_res[:valid]).to be(true)
    expect(valid_res[:payload][:user_id]).to eq(42)

    bad_res = described_class.new(token: "bad.token.here").call
    expect(bad_res[:valid]).to be(false)
  end
end
