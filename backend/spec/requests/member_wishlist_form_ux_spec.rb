# frozen_string_literal: true

require "rails_helper"

# New wishlist form: CR date hint + clearer field spacing.
# Traceability: [REQ-WISH-004], [REQ-USER-002]
RSpec.describe "Member new wishlist form UX", type: :request do
  let(:member) { create(:user, username: "form_ux_member", locale: "es") }

  def login_web!(user)
    post "/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!"
    }
  end

  before { login_web!(member) }

  it "shows dd/mm/yyyy event-date guidance and spaced fields [REQ-WISH-004]" do
    get new_member_wishlist_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("dd/mm/yyyy")
    expect(response.body).to include("wishlist-form-spaced")
      .or include('class="space-y-5"')
      .or include("space-y-5")
    expect(response.body).to include("event_date").or include("wishlist[event_date]")
  end
end
