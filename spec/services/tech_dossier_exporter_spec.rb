require "rails_helper"

RSpec.describe TechDossierExporter do
  it "compiles a markdown technical operations dossier" do
    result = described_class.new.call
    expect(result[:markdown]).to include("# BugTrackr Technical & Operations Dossier")
    expect(result[:security_score]).to be_between(0, 100)
  end
end
