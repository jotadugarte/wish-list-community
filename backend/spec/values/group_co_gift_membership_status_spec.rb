# frozen_string_literal: true

require "rails_helper"

RSpec.describe GroupCoGiftMembershipStatus do
  it "accepts allowed membership statuses [REQ-COGIFT-001]" do
    %w[pending accepted declined removed left].each do |status|
      expect(described_class.new(status).value).to eq(status)
    end
  end

  it "rejects unknown status [REQ-COGIFT-001]" do
    expect { described_class.new("cooperacha") }.to raise_error(ArgumentError)
  end
end
