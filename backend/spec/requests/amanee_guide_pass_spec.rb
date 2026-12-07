# frozen_string_literal: true

require "rails_helper"

# [REQ-ARCH-001] O1/O10A — style-guide pass on remaining member surfaces (no new mock layouts).
RSpec.describe "AMANEE style-guide pass [REQ-ARCH-001]", type: :request do
  let(:member) { create(:user, username: "guide_pass_member", locale: "es") }

  def login_web!(user)
    post "/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!"
    }
  end

  it "member wishlists/friends/settings/notifications/activities use brand fonts and visible controls [REQ-ARCH-001]" do
    login_web!(member)
    {
      "/app/wishlists" => "wishlists",
      "/app/friends" => "friends",
      "/app/settings" => "settings",
      "/app/notifications" => "notifications",
      "/app/activities" => "activities"
    }.each do |path, label|
      get path
      expect(response).to have_http_status(:ok), label
      body = response.body
      expect(body).to include("--font-heading").or include("Fredoka")
      expect(body).to include("--font-body").or include("Plus Jakarta")
      expect(body).to include("amanee-tab-bar").or include("member-nav")
      expect(body).to include("amanee-icon-star")
      expect(body).to include("rounded").or include("border")
    end
  end
end
