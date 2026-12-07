# frozen_string_literal: true

require "rails_helper"

# [REQ-WISH-001] [REQ-WISH-004] O10A / FC2 / FC3 — Agregar menu flows.
RSpec.describe "Member Agregar flows [REQ-WISH-001] [REQ-WISH-004]", type: :request do
  let(:member) { create(:user, username: "agregar_member", locale: "es") }

  def login_web!(user)
    post "/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!"
    }
  end

  before { login_web!(member) }

  it "Nueva lista opens wishlist new with optional event_date (FC2) [REQ-WISH-004]" do
    get new_member_wishlist_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("event_date").or include("name=\"wishlist[event_date]\"")
  end

  it "Nuevo regalo with wishlists opens picker then item form (FC3)" do
    wishlist = create(:wishlist, owner: member, title: "Lista para regalo")
    get new_member_gift_picker_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Lista para regalo")
    expect(response.body).to include(new_member_wishlist_item_path(wishlist))

    get new_member_wishlist_item_path(wishlist)
    expect(response).to have_http_status(:ok)
  end

  it "Nuevo regalo with zero wishlists points to create wishlist (FC3)" do
    get new_member_gift_picker_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(new_member_wishlist_path)
    expect(response.body).to include("Nueva lista").or include("Crear lista").or include("lista")
  end
end
