# frozen_string_literal: true

require "rails_helper"

# [REQ-USER-005] O5A — ProfileInitials fallback when no photo.
RSpec.describe ProfileInitials do
  it "derives up to two initials from username [REQ-USER-005]" do
    user = build(:user, username: "alice_wonder")
    expect(described_class.for(user).value).to eq("AW")
  end

  it "falls back to a single letter when username has one token [REQ-USER-005]" do
    user = build(:user, username: "bob")
    expect(described_class.for(user).value).to eq("B")
  end
end
