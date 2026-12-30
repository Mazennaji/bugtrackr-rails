require "rails_helper"

RSpec.describe EmailAddressLinter do
  it "validates, normalizes, and flags disposable domains" do
    ok = described_class.new(email: "  Dev@Example.COM ").call
    expect(ok[:valid]).to be(true)
    expect(ok[:normalized]).to eq("dev@example.com")
    expect(ok[:disposable]).to be(false)

    disposable = described_class.new(email: "user@mailinator.com").call
    expect(disposable[:disposable]).to be(true)
  end
end
