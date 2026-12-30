require "rails_helper"

RSpec.describe SlugGeneratorTool do
  it "generates URL slugs, branch names, and case variants" do
    result = described_class.new(text: "Fix Auth Token Refresh!").call
    expect(result[:slug]).to eq("fix-auth-token-refresh")
    expect(result[:feat_branch]).to eq("feat/fix-auth-token-refresh")
    expect(result[:snake_case]).to eq("fix_auth_token_refresh")
    expect(result[:constant_case]).to eq("FIX_AUTH_TOKEN_REFRESH")
  end
end
