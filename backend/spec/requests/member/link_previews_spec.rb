# frozen_string_literal: true

require "rails_helper"
require "webmock/rspec"

RSpec.describe "Member::LinkPreviews", type: :request do
  let(:user) { create(:user) }

  before do
    WebMock.disable_net_connect!(allow_localhost: false)
    allow(Addrinfo).to receive(:getaddrinfo).and_return([ Addrinfo.ip("203.0.113.10") ])
    post session_path, params: { email_address: user.email_address, password: "SecurePassword123!" }
  end

  after { WebMock.allow_net_connect! }

  describe "POST /app/link_previews [REQ-ITEM-006]" do
    it "returns suggested price JSON for the signed-in owner [REQ-ITEM-006]" do
      stub_request(:get, "https://shop.example/p/1").to_return(
        status: 200,
        body: <<~HTML
          <meta property="og:title" content="Gadget" />
          <meta property="og:price:amount" content="19.99" />
          <meta property="og:price:currency" content="USD" />
        HTML
      )

      post member_link_previews_path, params: { url: "https://shop.example/p/1" }

      expect(response).to have_http_status(:ok)
      body = response.parsed_body
      expect(body["title"]).to eq("Gadget")
      expect(body["suggested_price_cents"]).to eq(1999)
      expect(body["suggested_currency"]).to eq("USD")
    end

    it "requires a signed-in session [REQ-ITEM-006]" do
      delete session_path
      post member_link_previews_path, params: { url: "https://shop.example/p/1" }
      expect(response).to redirect_to(new_session_path)
    end
  end
end

RSpec.describe "Member::Items preview fields [REQ-ITEM-006]", type: :request do
  let(:user) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: user) }

  before do
    post session_path, params: { email_address: user.email_address, password: "SecurePassword123!" }
  end

  it "new item form exposes price fields and preview controls [REQ-ITEM-006]" do
    get new_member_wishlist_item_path(wishlist)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('name="item[price_cents]"')
    expect(response.body).to include('name="item[currency]"')
    expect(response.body).to include("link-preview")
    expect(response.body).to include("link-preview#preview")
  end

  it "edit item form exposes price fields and preview controls [REQ-ITEM-006]" do
    item = create(:item, wishlist: wishlist, title: "Taza", price_cents: 500, currency: "CRC")
    get edit_member_item_path(item)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('name="item[price_cents]"')
    expect(response.body).to include('name="item[currency]"')
    expect(response.body).to include("link-preview")
    expect(response.body).to include("link-preview#preview")
  end

  it "saves confirmed price from form fields without preview persist [REQ-ITEM-006]" do
    post member_wishlist_items_path(wishlist), params: {
      item: {
        title: "Gadget",
        price_cents: "1999",
        currency: "USD",
        links: [ "https://shop.example/p/1" ]
      }
    }
    expect(response).to redirect_to(member_wishlist_path(wishlist))
    item = wishlist.items.kept.last
    expect(item.price_cents).to eq(1999)
    expect(item.currency).to eq("USD")
  end
end
