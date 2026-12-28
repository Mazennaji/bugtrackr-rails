require "rails_helper"

RSpec.describe PasswordEntropyEstimator do
  it "estimates entropy bits and strength tier" do
    weak = described_class.new(candidate: "abc").call
    expect(weak[:tier]).to eq("Weak")

    strong = described_class.new(candidate: "Tr0ub4dor&3#CorrectHorse!").call
    expect(strong[:tier]).to eq("Strong")
    expect(strong[:entropy_bits]).to be >= 80
  end
end
