# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Email confirmation web + API surfaces [REQ-AUTH-004] [REQ-ARCH-001]", type: :request do
  include ActiveJob::TestHelper

  let(:unconfirmed) { create(:user, :unconfirmed) }
  let(:confirmed) { create(:user) }

  def bearer_for(user)
    _token, raw = ApiToken.issue_for!(user, device_name: "test")
    raw
  end

  describe "GET /confirm-email [REQ-AUTH-004] O4A O7A" do
    it "redeems a valid token and shows short success + CTA [REQ-AUTH-004] O7A" do
      token = EmailConfirmationToken.issue_for!(unconfirmed)

      get email_confirmation_path, params: { token: token }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("email_confirmation.page.success_heading"))
      expect(response.body).to include(I18n.t("email_confirmation.page.cta"))
      expect(unconfirmed.reload).to be_email_confirmed
    end

    it "shows a friendly failure for invalid tokens [REQ-AUTH-004] FC2" do
      get email_confirmation_path, params: { token: "bogus" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t("email_confirmation.page.invalid_heading"))
    end
  end

  describe "POST resend [REQ-AUTH-004] O5A" do
    it "enqueues confirmation mail via API when unconfirmed [REQ-AUTH-004] O5A" do
      raw = bearer_for(unconfirmed)

      expect {
        post "/api/v1/email_confirmation/resend", headers: { "Authorization" => "Bearer #{raw}" }, as: :json
      }.to have_enqueued_mail(EmailConfirmationMailer, :confirmation_email)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["error_key"]).to be_nil
    end

    it "declares rate_limit on API and Hotwire resend [REQ-AUTH-004] O5A" do
      api_src = File.read(Rails.root.join("app/controllers/api/v1/email_confirmations_controller.rb"))
      web_src = File.read(Rails.root.join("app/controllers/member/email_confirmations_controller.rb"))
      expect(api_src).to match(/rate_limit\s+to:\s*\d+,\s*within:/)
      expect(web_src).to match(/rate_limit\s+to:\s*\d+,\s*within:/)
    end
  end

  describe "social gate API responses [REQ-AUTH-004] O2A" do
    it "returns 403 with email_unconfirmed on search for unconfirmed users [REQ-AUTH-004]" do
      raw = bearer_for(unconfirmed)

      get "/api/v1/users/search", params: { q: "ab" }, headers: { "Authorization" => "Bearer #{raw}" }

      expect(response).to have_http_status(:forbidden)
      expect(response.parsed_body["error_key"]).to eq(SocialAccessGate::ERROR_KEY)
    end

    it "exposes email_confirmed on /api/v1/me [REQ-AUTH-004]" do
      raw = bearer_for(unconfirmed)
      get "/api/v1/me", headers: { "Authorization" => "Bearer #{raw}" }
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["email_confirmed"]).to be(false)

      raw2 = bearer_for(confirmed)
      get "/api/v1/me", headers: { "Authorization" => "Bearer #{raw2}" }
      expect(response.parsed_body["email_confirmed"]).to be(true)
    end
  end
end
