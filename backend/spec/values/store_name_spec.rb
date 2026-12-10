# frozen_string_literal: true

require "rails_helper"

RSpec.describe StoreName do
  it "normalizes and freezes a valid store label [REQ-ITEM-006]" do
    name = described_class.new("  Amazon  ")
    expect(name.value).to eq("Amazon")
    expect(name.value).to be_frozen
  end

  it "try returns nil for blank and raises for overlong [REQ-ITEM-006]" do
    expect(described_class.try("")).to be_nil
    expect(described_class.try(nil)).to be_nil
    expect {
      described_class.new("x" * (StoreName::MAX_LENGTH + 1))
    }.to raise_error(ArgumentError)
  end
end
