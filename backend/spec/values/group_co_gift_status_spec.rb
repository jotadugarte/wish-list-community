# frozen_string_literal: true

require "rails_helper"

RSpec.describe GroupCoGiftStatus, "[REQ-COGIFT-001]" do
  it "accepts open and dissolved [REQ-COGIFT-001]" do
    expect(described_class.new("open").open?).to eq(true)
    expect(described_class.new("dissolved").dissolved?).to eq(true)
  end

  it "rejects unknown values including marketing names [REQ-COGIFT-001]" do
    expect { described_class.new("cooperacha") }.to raise_error(ArgumentError)
  end
end
