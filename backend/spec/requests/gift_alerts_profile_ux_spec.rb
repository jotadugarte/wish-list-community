# frozen_string_literal: true

require "rails_helper"
require "webmock/rspec"

# Acceptance coverage for gift / avisos / profile UX package (Flutter + Hotwire parity).
# Traceability: [REQ-ITEM-003] [REQ-ITEM-006] [REQ-USER-002] [REQ-USER-005] [REQ-NOTIF-001]
RSpec.describe "Gift alerts profile UX package", type: :request do
  let(:user) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: user) }
  let(:api_headers) { { "Authorization" => "Bearer #{ApiToken.issue_for!(user).last}" } }

  def login_web!(u)
    post "/session", params: { email_address: u.email_address, password: "SecurePassword123!" }
  end

  describe "gift form copy + currency selector [REQ-ITEM-001] [REQ-USER-002]" do
    before { login_web!(user) }

    it "uses regalo copy on new item form" do
      get "/app/wishlists/#{wishlist.id}/items/new"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Agregar regalo").or include("Nuevo regalo")
      expect(response.body).to include("Guardar regalo")
      expect(response.body).not_to match(/Agregar ítem|Guardar ítem|Add item|Save item/i)
    end

    it "offers CRC/USD/EUR/MXN currency selector on new item form" do
      get "/app/wishlists/#{wishlist.id}/items/new"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("CRC")
      expect(response.body).to include("USD")
      expect(response.body).to include("EUR")
      expect(response.body).to include("MXN")
      expect(response.body).to match(/<select[^>]*name="item\[currency\]"/)
    end

    it "shows Spanish priority options on the form [REQ-ITEM-003]" do
      get "/app/wishlists/#{wishlist.id}/items/new"
      expect(response).to have_http_status(:ok)
      %w[Baja Media Alta Imprescindible].each do |label|
        expect(response.body).to include(label)
      end
      expect(response.body).not_to include(">must_have<")
    end
  end

  describe "item save errors in Spanish [REQ-USER-002]" do
    it "returns Spanish validation errors for price without currency" do
      I18n.with_locale(:es) do
        post "/api/v1/wishlists/#{wishlist.id}/items",
             params: { item: { title: "Auriculares", price_cents: 1500 } },
             headers: api_headers
        expect(response).to have_http_status(:unprocessable_content)
        errors = response.parsed_body["errors"].join(" ")
        expect(errors).to match(/precio|moneda|ambos/i)
        expect(errors).not_to match(/translation missing|missing translation/i)
        expect(errors).not_to eq("price_cents and currency must both be present or both blank")
      end
    end

    it "renders Spanish field errors on Hotwire gift create" do
      login_web!(user)
      I18n.with_locale(:es) do
        post "/app/wishlists/#{wishlist.id}/items",
             params: { item: { title: "Auriculares", priority: "medium", price_cents: 1500 } }
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to match(/precio|moneda|ambos/i)
        expect(response.body).not_to match(/translation missing|missing translation/i)
      end
    end
  end

  describe "link preview store_name [REQ-ITEM-006]" do
    before do
      WebMock.disable_net_connect!(allow_localhost: false)
      allow(Addrinfo).to receive(:getaddrinfo).and_return([ Addrinfo.ip("203.0.113.10") ])
    end

    after { WebMock.allow_net_connect! }

    it "returns product title, money, image, and separate store_name" do
      stub_request(:get, "https://shop.example/p/1").to_return(
        status: 200,
        body: <<~HTML
          <meta property="og:title" content="Audífonos inalámbricos" />
          <meta property="og:site_name" content="Amazon" />
          <meta property="og:image" content="https://cdn.example/i.png" />
          <meta property="og:price:amount" content="49.99" />
          <meta property="og:price:currency" content="USD" />
        HTML
      )

      post "/api/v1/link_previews", params: { url: "https://shop.example/p/1" }, headers: api_headers
      expect(response).to have_http_status(:ok)
      body = response.parsed_body
      expect(body["title"]).to eq("Audífonos inalámbricos")
      expect(body["store_name"]).to eq("Amazon")
      expect(body["image_url"]).to eq("https://cdn.example/i.png")
      expect(body["suggested_price_cents"]).to eq(4999)
      expect(body["suggested_currency"]).to eq("USD")
      expect(body["title"]).not_to eq(body["store_name"])
    end

    it "signals scrape failure clearly for empty/blocked previews" do
      stub_request(:get, "https://shop.example/blocked").to_return(status: 403, body: "Nope")

      post "/api/v1/link_previews", params: { url: "https://shop.example/blocked" }, headers: api_headers
      expect(response).to have_http_status(:ok)
      body = response.parsed_body
      expect(body["title"]).to eq("")
      expect(
        body["error"].present? || body["error_key"].present? || body["blocked"] == true
      ).to eq(true)
    end
  end

  describe "notification prefs three masters [REQ-NOTIF-001]" do
    before { login_web!(user) }

    it "shows three Spanish master toggles instead of raw event keys" do
      get "/app/settings/notification_preferences"
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("friend.request_received")
      expect(response.body).to match(/Teléfono|teléfono/)
      expect(response.body).to match(/Correo|correo/)
      expect(response.body).to match(/[Rr]ecordatorio/)
      expect(response.body).to include('name="notification_preference[masters][push]"')
        .or include('pref_master_push')
        .or include('masters[push]')
    end

    it "maps master updates without wiping unrelated prior prefs" do
      NotificationPreference.create!(
        user: user,
        channels: {
          "friend.request_received" => { "email" => true, "in_app" => true, "push" => true },
          "gift.thank_you" => { "email" => true, "in_app" => true, "push" => true }
        }
      )

      patch "/app/settings/notification_preferences", params: {
        notification_preference: {
          masters: { "push" => "0", "email" => "1", "reminders" => "1" }
        }
      }
      expect(response).to be_redirect
      pref = NotificationPreference.find_by!(user_id: user.id)
      expect(pref.enabled_channels_for("friend.request_received")["push"]).to eq(false)
      expect(pref.enabled_channels_for("gift.thank_you")["email"]).to eq(true)
    end
  end

  describe "legacy currency outside selector list [REQ-ITEM-001]" do
    it "still loads an item whose currency is outside CRC/USD/EUR/MXN" do
      item = create(:item, wishlist: wishlist, title: "Rare", currency: "GBP", price_cents: 1000)
      login_web!(user)
      get "/app/items/#{item.id}/edit"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("GBP")
    end
  end

  describe "Hotwire edit clears and persists preview chrome [REQ-ITEM-001] [REQ-ITEM-006]" do
    before { login_web!(user) }

    it "clears currency and price when blanked on edit" do
      item = create(:item, wishlist: wishlist, title: "Auriculares", currency: "USD", price_cents: 1500)
      patch "/app/items/#{item.id}", params: {
        item: { title: "Auriculares", priority: item.priority, currency: "", price_cents: "" }
      }
      expect(response).to be_redirect
      item.reload
      expect(item.currency).to be_nil
      expect(item.price_cents).to be_nil
    end

    it "folds Tienda store_name into specifications on create" do
      I18n.with_locale(:es) do
        post "/app/wishlists/#{wishlist.id}/items", params: {
          item: { title: "Audífonos", priority: "medium" },
          store_name: "Amazon"
        }
        expect(response).to be_redirect
        created = wishlist.items.order(:id).last
        expect(created.specifications).to include("Amazon")
        expect(created.specifications).to match(/Tienda|Store/)
      end
    end

    it "rebinds Tienda after a failed create so retry keeps the store" do
      I18n.with_locale(:es) do
        post "/app/wishlists/#{wishlist.id}/items", params: {
          item: { title: "Audífonos", priority: "medium", price_cents: "1500" },
          store_name: "Amazon"
        }
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('value="Amazon"')
      end
    end

    it "returns 422 not 500 for non-integer price_cents on create" do
      post "/app/wishlists/#{wishlist.id}/items", params: {
        item: { title: "Audífonos", priority: "medium", price_cents: "10.5", currency: "USD" }
      }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response).not_to have_http_status(:internal_server_error)
    end

    it "prefills Tienda on edit and shows specifications on the wishlist" do
      item = create(
        :item,
        wishlist: wishlist,
        title: "Audífonos",
        specifications: "Tienda: Amazon\nNavy"
      )
      get "/app/items/#{item.id}/edit"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('value="Amazon"')
      expect(response.body).to include("Navy")

      get "/app/wishlists/#{wishlist.id}"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Tienda: Amazon")
    end

    it "replaces prior Tienda line instead of stacking duplicates" do
      item = create(
        :item,
        wishlist: wishlist,
        title: "Audífonos",
        priority: "medium",
        specifications: "Tienda: Amazon\nNavy"
      )
      I18n.with_locale(:es) do
        patch "/app/items/#{item.id}", params: {
          item: {
            title: "Audífonos",
            priority: "medium",
            specifications: "Tienda: Amazon\nNavy"
          },
          store_name: "Walmart"
        }
        expect(response).to be_redirect
        item.reload
        expect(item.specifications).to include("Walmart")
        expect(item.specifications).to include("Navy")
        expect(item.specifications).not_to include("Amazon")
        expect(item.specifications.scan(/Tienda:/).size).to eq(1)
      end
    end

    it "keeps typed edit fields after invalid price_cents" do
      item = create(:item, wishlist: wishlist, title: "Viejo", priority: "medium")
      patch "/app/items/#{item.id}", params: {
        item: {
          title: "Nuevo título",
          priority: "high",
          price_cents: "10.5",
          currency: "USD"
        },
        store_name: "Amazon"
      }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('value="Nuevo título"')
      expect(response.body).to include('value="Amazon"')
      expect(response.body).to include('value="USD"')
    end

    it "clears Tienda from specifications when store_name is blanked" do
      item = create(
        :item,
        wishlist: wishlist,
        title: "Audífonos",
        priority: "medium",
        specifications: "Tienda: Amazon\nNavy"
      )
      patch "/app/items/#{item.id}", params: {
        item: { title: "Audífonos", priority: "medium", specifications: "Navy" },
        store_name: ""
      }
      expect(response).to be_redirect
      item.reload
      expect(item.specifications).to eq("Navy")
      expect(item.specifications).not_to include("Amazon")
    end

    it "does not duplicate Tienda inside the specifications textarea on edit" do
      item = create(
        :item,
        wishlist: wishlist,
        title: "Audífonos",
        specifications: "Tienda: Amazon\nNavy"
      )
      get "/app/items/#{item.id}/edit"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('value="Amazon"')
      expect(response.body).to match(/name="item\[specifications\]"[^>]*>\s*Navy\s*</m)
        .or include(">Navy<")
      expect(response.body).not_to match(/name="item\[specifications\]"[^>]*>[^<]*Tienda: Amazon/m)
    end
  end

  describe "API store_name fold [REQ-ITEM-006]" do
    it "folds store_name into specifications on create and clears on update" do
      I18n.with_locale(:es) do
        post "/api/v1/wishlists/#{wishlist.id}/items",
             params: {
               item: { title: "Audífonos", priority: "medium", specifications: "Navy" },
               store_name: "Amazon"
             },
             headers: api_headers,
             as: :json
        expect(response).to have_http_status(:created)
        item = wishlist.items.order(:id).last
        expect(item.specifications).to include("Amazon")
        expect(item.specifications).to include("Navy")

        patch "/api/v1/items/#{item.id}",
              params: {
                item: { specifications: "Navy" },
                store_name: ""
              },
              headers: api_headers,
              as: :json
        expect(response).to have_http_status(:ok)
        expect(item.reload.specifications).to eq("Navy")
      end
    end

    it "does not wipe store when store_name key is omitted on PATCH" do
      item = create(
        :item,
        wishlist: wishlist,
        title: "Audífonos",
        specifications: "Tienda: Amazon\nNavy"
      )
      patch "/api/v1/items/#{item.id}",
            params: { item: { title: "Audífonos nuevo" } },
            headers: api_headers,
            as: :json
      expect(response).to have_http_status(:ok)
      item.reload
      expect(item.title).to eq("Audífonos nuevo")
      expect(item.specifications).to include("Amazon")
      expect(item.specifications).to include("Navy")
    end
  end
end
