# frozen_string_literal: true

require "rails_helper"

RSpec.describe ActivityReceivedTipQuery do
  let(:creator) { create(:user) }
  let(:carlos) { create(:user) }
  let(:ana) { create(:user) }

  def open_activity!(name:)
    activity = Activity.create!(
      creator: creator,
      name: name,
      currency: "CRC",
      assignment_mode: "open_gifting",
      visibility_mode: "all_participants",
      reservation_visibility: "hidden_from_recipient",
      budget_mode: "none"
    )
    [ carlos, ana ].each do |user|
      ActivityParticipant.invite!(activity: activity, user: user, actor: creator).accept!
    end
    ActivityOpenGiftingService.arrancar!(activity: activity, actor: creator)
    activity
  end

  def activity_item!(activity, owner, title:)
    list = Wishlist.find_by!(activity_id: activity.id, owner_id: owner.id)
    create(:item, wishlist: list, title: title)
  end

  def receive!(item, gifter:)
    GiftRecord.create!(item: item, gifter: gifter, status: "received_confirmed")
  end

  describe ".call [REQ-ACT-006]" do
    it "returns title-only tip for Ana's activity-received gifts when Carlos can view [REQ-ACT-006] [O3′A] [O4A] [O5A]" do
      past = open_activity!(name: "Past")
      current = open_activity!(name: "Current")
      receive!(activity_item!(past, ana, title: "Auriculares"), gifter: creator)
      receive!(activity_item!(past, ana, title: "Libro"), gifter: carlos)

      tip = described_class.call(
        viewer: carlos,
        owner_wishlist: Wishlist.find_by!(activity_id: current.id, owner_id: ana.id)
      )

      expect(tip).to be_a(ActivityReceivedGiftTip)
      expect(tip.titles.map(&:value)).to match_array(%w[Auriculares Libro])
      expect(tip.as_json.keys).to eq([ "titles" ])
      expect(tip.as_json.to_s).not_to include(creator.id.to_s)
      expect(tip.as_json.to_s).not_to include("gifter")
    end

    it "excludes personal-list received gifts [REQ-ACT-006] [O5A]" do
      current = open_activity!(name: "Current")
      personal = create(:wishlist, owner: ana, title: "Personal")
      personal_item = create(:item, wishlist: personal, title: "Solo personal")
      receive!(personal_item, gifter: creator)

      tip = described_class.call(
        viewer: carlos,
        owner_wishlist: Wishlist.find_by!(activity_id: current.id, owner_id: ana.id)
      )

      expect(tip).to be_nil
    end

    it "omits tip when Ana opted out at join [REQ-ACT-006] [O6]" do
      past = open_activity!(name: "Past")
      receive!(activity_item!(past, ana, title: "Viejo"), gifter: creator)

      current = Activity.create!(
        creator: creator,
        name: "Current opt-out",
        currency: "CRC",
        assignment_mode: "open_gifting",
        visibility_mode: "all_participants",
        reservation_visibility: "hidden_from_recipient",
        budget_mode: "none"
      )
      ActivityParticipant.invite!(activity: current, user: carlos, actor: creator).accept!
      ActivityParticipant.invite!(activity: current, user: ana, actor: creator)
        .accept!(hide_received_gift_tip: true)
      ActivityOpenGiftingService.arrancar!(activity: current, actor: creator)

      tip = described_class.call(
        viewer: carlos,
        owner_wishlist: Wishlist.find_by!(activity_id: current.id, owner_id: ana.id)
      )
      expect(tip).to be_nil
    end

    it "omits tip when viewer cannot view the list [REQ-ACT-006]" do
      past = open_activity!(name: "Past")
      receive!(activity_item!(past, ana, title: "X"), gifter: creator)
      stranger = create(:user)

      tip = described_class.call(
        viewer: stranger,
        owner_wishlist: Wishlist.find_by!(activity_id: past.id, owner_id: ana.id)
      )
      expect(tip).to be_nil
    end

    it "caps titles at 10 [REQ-ACT-006] [FC3]" do
      past = open_activity!(name: "Past")
      current = open_activity!(name: "Current")
      12.times do |i|
        receive!(activity_item!(past, ana, title: "Gift #{i}"), gifter: creator)
      end

      tip = described_class.call(
        viewer: carlos,
        owner_wishlist: Wishlist.find_by!(activity_id: current.id, owner_id: ana.id)
      )
      expect(tip.titles.size).to eq(10)
    end

    it "keeps title when item is soft-deleted after received [REQ-ACT-006] [FC4]" do
      past = open_activity!(name: "Past")
      current = open_activity!(name: "Current")
      item = activity_item!(past, ana, title: "Borrado")
      receive!(item, gifter: creator)
      item.soft_delete!(actor: ana)

      tip = described_class.call(
        viewer: carlos,
        owner_wishlist: Wishlist.find_by!(activity_id: current.id, owner_id: ana.id)
      )
      expect(tip.titles.map(&:value)).to include("Borrado")
    end

    it "omits tip when viewer is the list owner [REQ-ACT-006]" do
      past = open_activity!(name: "Past")
      current = open_activity!(name: "Current")
      receive!(activity_item!(past, ana, title: "Own"), gifter: creator)

      tip = described_class.call(
        viewer: ana,
        owner_wishlist: Wishlist.find_by!(activity_id: current.id, owner_id: ana.id)
      )
      expect(tip).to be_nil
    end

    it "truncates overlong titles instead of raising [REQ-ACT-006]" do
      past = open_activity!(name: "Past")
      current = open_activity!(name: "Current")
      long_title = "A" * 260
      receive!(activity_item!(past, ana, title: long_title), gifter: creator)

      tip = described_class.call(
        viewer: carlos,
        owner_wishlist: Wishlist.find_by!(activity_id: current.id, owner_id: ana.id)
      )
      expect(tip).to be_a(ActivityReceivedGiftTip)
      expect(tip.titles.first.value.length).to eq(ReceivedGiftTitle::MAX_LENGTH)
    end
  end
end
