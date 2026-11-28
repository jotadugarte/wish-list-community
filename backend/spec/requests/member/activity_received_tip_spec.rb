# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Member Hotwire received gift tip [REQ-ACT-006]", type: :request do
  let(:creator) { create(:user, username: "tip_creator", password: "SecurePassword123!", password_confirmation: "SecurePassword123!") }
  let(:carlos) { create(:user, username: "tip_carlos", password: "SecurePassword123!", password_confirmation: "SecurePassword123!") }
  let(:ana) { create(:user, username: "tip_ana", password: "SecurePassword123!", password_confirmation: "SecurePassword123!") }

  def login_web!(user)
    post session_path, params: { email_address: user.email_address, password: "SecurePassword123!" }
  end

  def sealed_open!(name:)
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

  it "shows tip titles on the activity board when opening a peer list [REQ-ACT-006] [O2A] [O4A]" do
    past = sealed_open!(name: "Past tip")
    item = create(:item, wishlist: Wishlist.find_by!(activity_id: past.id, owner_id: ana.id), title: "Auriculares")
    GiftRecord.create!(item: item, gifter: creator, status: "received_confirmed")

    current = sealed_open!(name: "Current tip")
    list = Wishlist.find_by!(activity_id: current.id, owner_id: ana.id)

    login_web!(carlos)
    get member_activity_path(current)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("data-testid=\"received-gift-tip-#{list.id}\"")
    expect(response.body).to include("Auriculares")
    expect(response.body).not_to include(creator.email_address)
  end

  it "exposes join-time opt-out on create form [REQ-ACT-006] [FC2A]" do
    login_web!(creator)
    get new_member_activity_path
    expect(response.body).to include("activity_hide_received_gift_tip")
    expect(response.body).to include(I18n.t("activities.hide_received_gift_tip_label"))
  end

  it "accepts with hide_received_gift_tip on Hotwire accept [REQ-ACT-006] [O6]" do
    activity = Activity.create!(
      creator: creator,
      name: "Join opt",
      currency: "CRC",
      assignment_mode: "open_gifting",
      visibility_mode: "all_participants",
      reservation_visibility: "hidden_from_recipient",
      budget_mode: "none"
    )
    ActivityParticipant.invite!(activity: activity, user: ana, actor: creator)

    login_web!(ana)
    post accept_member_activity_path(activity), params: { hide_received_gift_tip: "1" }
    expect(response).to redirect_to(member_activity_path(activity))
    expect(activity.participants.find_by!(user: ana).hide_received_gift_tip).to eq(true)
  end
end
