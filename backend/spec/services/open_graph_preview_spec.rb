# frozen_string_literal: true

require "rails_helper"
require "webmock/rspec"

RSpec.describe OpenGraphPreview do
  before { WebMock.disable_net_connect!(allow_localhost: false) }
  after { WebMock.allow_net_connect! }

  describe "extract [REQ-ITEM-006]" do
    it "returns og:title and og:image from mocked HTML [REQ-ITEM-006]" do
      stub_request(:get, "https://shop.example/product/1")
        .to_return(
          status: 200,
          body: <<~HTML
            <html><head>
              <meta property="og:title" content="Cool Gadget" />
              <meta property="og:image" content="https://cdn.example/img.webp" />
            </head></html>
          HTML
        )

      allow(Addrinfo).to receive(:getaddrinfo).and_return(
        [ Addrinfo.ip("203.0.113.10") ]
      )

      result = described_class.fetch("https://shop.example/product/1")
      expect(result[:title]).to eq("Cool Gadget")
      expect(result[:image_url]).to eq("https://cdn.example/img.webp")
      expect(result[:source_url]).to eq("https://shop.example/product/1")
    end

    it "rejects SSRF targets without connecting [REQ-ITEM-006]" do
      %w[
        http://127.0.0.1/secret
        http://10.0.0.1/secret
        http://169.254.169.254/latest/meta-data
      ].each do |evil|
        allow(Addrinfo).to receive(:getaddrinfo).and_return(
          [ Addrinfo.ip(URI.parse(evil).host) ]
        )
        result = described_class.fetch(evil)
        expect(result[:title]).to eq("")
        expect(result[:image_url]).to eq("")
        expect(WebMock).not_to have_requested(:get, evil)
      end
    end

    it "rejects IPv4-mapped IPv6 loopback as SSRF [REQ-ITEM-006]" do
      allow(Addrinfo).to receive(:getaddrinfo).and_return(
        [ Addrinfo.ip("::ffff:127.0.0.1") ]
      )
      result = described_class.fetch("http://example.test/secret")
      expect(result[:title]).to eq("")
      expect(result[:image_url]).to eq("")
    end

    it "extracts og:price amount and currency [REQ-ITEM-006]" do
      stub_public_shop(
        <<~HTML
          <html><head>
            <meta property="og:title" content="Gadget" />
            <meta property="og:price:amount" content="19.99" />
            <meta property="og:price:currency" content="USD" />
          </head></html>
        HTML
      )
      result = described_class.fetch("https://shop.example/product/1")
      expect(result[:suggested_price_cents]).to eq(1999)
      expect(result[:suggested_currency]).to eq("USD")
    end

    it "extracts product:price meta tags [REQ-ITEM-006]" do
      stub_public_shop(
        <<~HTML
          <html><head>
            <meta property="product:price:amount" content="2500" />
            <meta property="product:price:currency" content="CRC" />
          </head></html>
        HTML
      )
      result = described_class.fetch("https://shop.example/product/1")
      expect(result[:suggested_price_cents]).to eq(250_000)
      expect(result[:suggested_currency]).to eq("CRC")
    end

    it "extracts a single clear JSON-LD Offer [REQ-ITEM-006]" do
      stub_public_shop(
        <<~HTML
          <html><head>
            <script type="application/ld+json">
              {"@type":"Product","offers":{"@type":"Offer","price":"12.50","priceCurrency":"EUR"}}
            </script>
          </head></html>
        HTML
      )
      result = described_class.fetch("https://shop.example/product/1")
      expect(result[:suggested_price_cents]).to eq(1250)
      expect(result[:suggested_currency]).to eq("EUR")
    end

    it "suggests amount without currency when ISO currency missing [REQ-ITEM-006]" do
      stub_public_shop(
        <<~HTML
          <html><head>
            <meta property="og:price:amount" content="10.00" />
            <meta property="og:price:currency" content="$" />
          </head></html>
        HTML
      )
      result = described_class.fetch("https://shop.example/product/1")
      expect(result[:suggested_price_cents]).to eq(1000)
      expect(result[:suggested_currency]).to be_nil
    end

    it "returns empty suggestions when multiple conflicting prices [REQ-ITEM-006]" do
      stub_public_shop(
        <<~HTML
          <html><head>
            <meta property="og:price:amount" content="10.00" />
            <meta property="og:price:currency" content="USD" />
            <meta property="product:price:amount" content="20.00" />
            <meta property="product:price:currency" content="USD" />
          </head></html>
        HTML
      )
      result = described_class.fetch("https://shop.example/product/1")
      expect(result[:suggested_price_cents]).to be_nil
      expect(result[:suggested_currency]).to be_nil
    end

    it "returns empty suggestions when no price present [REQ-ITEM-006]" do
      stub_public_shop(
        <<~HTML
          <html><head>
            <meta property="og:title" content="Cool Gadget" />
          </head></html>
        HTML
      )
      result = described_class.fetch("https://shop.example/product/1")
      expect(result[:suggested_price_cents]).to be_nil
      expect(result[:suggested_currency]).to be_nil
    end

    it "returns empty suggestions for SSRF targets [REQ-ITEM-006]" do
      allow(Addrinfo).to receive(:getaddrinfo).and_return([ Addrinfo.ip("127.0.0.1") ])
      result = described_class.fetch("http://127.0.0.1/secret")
      expect(result[:suggested_price_cents]).to be_nil
      expect(result[:suggested_currency]).to be_nil
    end
  end

  def stub_public_shop(body)
    stub_request(:get, "https://shop.example/product/1").to_return(status: 200, body: body)
    allow(Addrinfo).to receive(:getaddrinfo).and_return([ Addrinfo.ip("203.0.113.10") ])
  end
end
