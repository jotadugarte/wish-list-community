# frozen_string_literal: true

require "rails_helper"

RSpec.describe "SocialAccessGate [REQ-AUTH-004] O1C O2A FC4 FC7" do
  let(:unconfirmed) { create(:user, :unconfirmed) }
  let(:confirmed) { create(:user) }

  describe ".allows_social? [REQ-AUTH-004]" do
    it "is false for unconfirmed users and true for confirmed users [REQ-AUTH-004] O1C" do
      expect(SocialAccessGate.allows_social?(unconfirmed)).to be(false)
      expect(SocialAccessGate.allows_social?(confirmed)).to be(true)
    end

    it "is false for nil or discarded users [REQ-AUTH-004]" do
      expect(SocialAccessGate.allows_social?(nil)).to be(false)
      unconfirmed.soft_delete!(actor: unconfirmed)
      expect(SocialAccessGate.allows_social?(unconfirmed.reload)).to be(false)
    end
  end

  describe ".allows? action matrix [REQ-AUTH-004] O2A FC4 FC7" do
    it "allows own lists/items/profile/settings and block/report while unconfirmed [REQ-AUTH-004] FC7" do
      %i[own_wishlists own_items profile settings block report].each do |action|
        expect(SocialAccessGate.allows?(unconfirmed, action)).to be(true), "expected #{action} allowed"
      end
    end

    it "denies search, friendships, activities, and co-gift while unconfirmed [REQ-AUTH-004] O2A FC4" do
      %i[search friendships activities co_gift].each do |action|
        expect(SocialAccessGate.allows?(unconfirmed, action)).to be(false), "expected #{action} denied"
      end
    end

    it "allows gated social actions once confirmed [REQ-AUTH-004]" do
      %i[search friendships activities co_gift].each do |action|
        expect(SocialAccessGate.allows?(confirmed, action)).to be(true)
      end
    end
  end
end
