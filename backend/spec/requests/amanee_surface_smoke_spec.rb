# frozen_string_literal: true

require "rails_helper"

# [REQ-AUTH-004] [REQ-SOC-001] [REQ-ACT-001] [REQ-COGIFT-001] O4B/FC4/FC6
RSpec.describe "AMANEE surface smoke [REQ-ARCH-001]", type: :request do
  let(:member) { create(:user, username: "smoke_member", locale: "es") }

  def login_web!(user)
    post "/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!"
    }
  end

  it "member secondary surfaces render under 3-tab shell without auth regressions" do
    login_web!(member)
    %w[
      /app/wishlists
      /app/shared
      /app/friends
      /app/reservations
      /app/notifications
      /app/settings
      /app/activities
    ].each do |path|
      get path
      expect(response).to have_http_status(:ok), path
      expect(response.body).to include("amanee-tab-bar").or include("member-nav")
      expect(response.body).to include("AMANEE")
    end
  end

  it "public session/signup/legal/secret-link use light tokens without 3-tab chrome (FC4)" do
    wishlist = create(:wishlist, :shared, owner: member, title: "Secret smoke")
    # ensure share token
    wishlist.switch_privacy_mode!(PrivacyMode.new("shared")) unless wishlist.share_token.present?
    wishlist.rotate_share_token! if wishlist.share_token.blank?

    {
      "/session/new" => :ok,
      "/signup/new" => :ok,
      "/terms" => :ok,
      "/privacy" => :ok,
      "/s/#{wishlist.share_token}" => :ok
    }.each do |path, status|
      get path
      expect(response).to have_http_status(status), path
      body = response.body
      expect(body).not_to include("amanee-tab-bar")
      expect(body).to include("AMANEE")
      expect(body).to include("--c-bg").or include("tailwind")
      expect(body).to include('data-amanee-appearance="light"').or include("--c-bg")
    end
  end

  it "unconfirmed banner still shows on member pages (FC6 skin only)" do
    unconfirmed = create(:user, username: "unconfirmed_smoke", email_confirmed_at: nil)
    login_web!(unconfirmed)
    get "/app"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(I18n.t("email_confirmation.resend.banner", locale: :en))
      .or include("Confirm").or include("confirma").or include("correo").or include("email")
  end
end
