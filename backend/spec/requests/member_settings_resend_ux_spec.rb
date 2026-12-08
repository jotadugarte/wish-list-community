# frozen_string_literal: true

require "rails_helper"

# Settings keeps a single resend control; global banner is discrete text+action.
# Traceability: [REQ-AUTH-004]
RSpec.describe "Member settings email resend UX", type: :request do
  let(:member) do
    create(
      :user,
      username: "unconfirmed_settings",
      locale: "es",
      email_confirmed_at: nil
    )
  end

  def login_web!(user)
    post "/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!"
    }
  end

  before { login_web!(member) }

  it "shows only one resend control on Settings [REQ-AUTH-004]" do
    get member_settings_path
    expect(response).to have_http_status(:ok)
    resend_hits = response.body.scan(%r{email_confirmation/resend|member_email_confirmation_resend}).size
    expect(resend_hits).to eq(1)
    expect(response.body).not_to include('bg-amber-50 p-4')
  end

  it "renders the global unconfirmed banner as discrete text+action [REQ-AUTH-004]" do
    get member_wishlists_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("email-confirm-banner-discrete")
    expect(response.body).to include(I18n.t("email_confirmation.resend.banner", locale: :es))
    expect(response.body).to include(I18n.t("email_confirmation.resend.button", locale: :es))
    expect(response.body).not_to match(/border-amber-300\s+bg-amber-50/)
  end
end
