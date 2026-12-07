# frozen_string_literal: true

require "rails_helper"

RSpec.describe "EmailConfirmationService token + mailer [REQ-AUTH-004] [REQ-AUTH-003]" do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, :unconfirmed) }

  describe ".enqueue_confirmation! [REQ-AUTH-004] O4A O5A" do
    it "enqueues EmailConfirmationMailer for an unconfirmed user [REQ-AUTH-004]" do
      expect {
        EmailConfirmationService.enqueue_confirmation!(user)
      }.to have_enqueued_mail(EmailConfirmationMailer, :confirmation_email)
    end

    it "does not enqueue mail when the user is already confirmed [REQ-AUTH-004]" do
      user.update!(email_confirmed_at: Time.current)

      expect {
        EmailConfirmationService.enqueue_confirmation!(user)
      }.not_to have_enqueued_mail(EmailConfirmationMailer, :confirmation_email)
    end
  end

  describe ".redeem! [REQ-AUTH-004] O4A FC2 FC6" do
    it "sets email_confirmed_at for a valid token [REQ-AUTH-004]" do
      token = EmailConfirmationToken.issue_for!(user)

      result = EmailConfirmationService.redeem!(token)

      expect(result).to eq(:confirmed)
      expect(user.reload).to be_email_confirmed
    end

    it "returns :already_confirmed idempotently when already confirmed [REQ-AUTH-004] FC2" do
      user.update!(email_confirmed_at: 1.day.ago)
      token = EmailConfirmationToken.issue_for!(user)

      expect(EmailConfirmationService.redeem!(token)).to eq(:already_confirmed)
      expect(user.reload).to be_email_confirmed
    end

    it "returns :invalid for blank, forged, or expired tokens [REQ-AUTH-004] FC2 FC6" do
      expect(EmailConfirmationService.redeem!("")).to eq(:invalid)
      expect(EmailConfirmationService.redeem!("not-a-real-token")).to eq(:invalid)

      issued_at = Time.current
      token = travel_to(issued_at) { EmailConfirmationToken.issue_for!(user) }
      travel_to(issued_at + EmailConfirmationToken::EXPIRES_IN + 1.minute) do
        expect(EmailConfirmationService.redeem!(token)).to eq(:invalid)
      end
    end
  end
end

RSpec.describe "Signup enqueues confirmation [REQ-AUTH-004]", type: :request do
  include ActiveJob::TestHelper

  let(:api_payload) do
    {
      email_address: "confirm_me@example.com",
      username: "confirm_me_user",
      password: "SecurePassword123!",
      password_confirmation: "SecurePassword123!",
      locale: "es",
      time_zone: "America/Costa_Rica",
      terms_accepted: true
    }
  end

  it "enqueues confirmation mail on API signup [REQ-AUTH-004]" do
    expect {
      post "/api/v1/signup", params: api_payload, as: :json
    }.to have_enqueued_mail(EmailConfirmationMailer, :confirmation_email)

    expect(response).to have_http_status(:created)
    expect(User.find_by!(username: "confirm_me_user")).not_to be_email_confirmed
  end

  it "enqueues confirmation mail on web signup [REQ-AUTH-004]" do
    expect {
      post "/signup", params: api_payload.merge(terms_accepted: "1")
    }.to have_enqueued_mail(EmailConfirmationMailer, :confirmation_email)

    expect(User.find_by!(username: "confirm_me_user")).not_to be_email_confirmed
  end
end

RSpec.describe "Password reset remains stub without mail [REQ-AUTH-003] O6A", type: :request do
  include ActiveJob::TestHelper

  it "returns 200 and enqueues no confirmation or reset mail [REQ-AUTH-003] O6A" do
    create(:user, email_address: "reset_stub@example.com", username: "reset_stub_user")

    expect {
      post "/api/v1/passwords", params: { email_address: "reset_stub@example.com" }, as: :json
    }.not_to have_enqueued_mail

    expect(response).to have_http_status(:ok)
  end
end
