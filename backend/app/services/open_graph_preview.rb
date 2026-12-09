# frozen_string_literal: true

require "net/http"
require "ipaddr"
require "timeout"

# Synchronous best-effort og:title / og:image extract with SSRF protections.
# Traceability: [REQ-ITEM-006]
class OpenGraphPreview
  TIMEOUT_SECONDS = 4
  MAX_BYTES = 512_000
  MAX_REDIRECTS = 3
  BLOCKED_NETWORKS = [
    IPAddr.new("0.0.0.0/8"),
    IPAddr.new("10.0.0.0/8"),
    IPAddr.new("127.0.0.0/8"),
    IPAddr.new("169.254.0.0/16"),
    IPAddr.new("172.16.0.0/12"),
    IPAddr.new("192.168.0.0/16"),
    IPAddr.new("::1/128"),
    IPAddr.new("fc00::/7"),
    IPAddr.new("fe80::/10")
  ].freeze

  # [REQ-ITEM-006] Returns hash with :title, :image_url, :source_url plus optional
  # :suggested_price_cents / :suggested_currency (nil when absent or ambiguous).
  def self.fetch(raw_url)
    new(raw_url).fetch
  end

  def initialize(raw_url)
    @url_vo = ExternalUrl.new(raw_url)
  end

  # [REQ-ITEM-006] SSRF-safe download of a remote image URL (bytes) or nil.
  def self.download_bytes(raw_url)
    new(raw_url).download_bytes
  end

  # [REQ-ITEM-006] Downloads response body with the same SSRF/timeout rules as HTML fetch.
  def download_bytes
    download_html(@url_vo.uri)
  rescue ArgumentError
    nil
  end

  # [REQ-ITEM-006] Best-effort; never raises for remote failures — returns empty fields.
  def fetch
    html = download_html(@url_vo.uri)
    return empty_result(error: "scrape_blocked") if html.nil?

    money = extract_suggested_money(html)
    title, store_name = split_title_and_store(html)
    {
      title: title,
      store_name: store_name,
      image_url: extract_meta(html, "og:image").to_s,
      source_url: @url_vo.value,
      suggested_price_cents: money.cents,
      suggested_currency: money.currency,
      error: nil
    }
  rescue ArgumentError
    empty_result(error: "scrape_blocked")
  end

  private

  def empty_result(error: nil)
    {
      title: "",
      store_name: "",
      image_url: "",
      source_url: @url_vo.value,
      suggested_price_cents: nil,
      suggested_currency: nil,
      error: error
    }
  end

  # [REQ-ITEM-006] Keep product title distinct from store/site name.
  def split_title_and_store(html)
    title = extract_meta(html, "og:title").to_s.strip
    store = extract_meta(html, "og:site_name").to_s.strip
    store = host_store_label if store.blank?
    title = "" if store.present? && title.casecmp?(store)
    [ title, store ]
  end

  def host_store_label
    host = @url_vo.uri.host.to_s.sub(/\Awww\./i, "")
    return "" if host.blank?

    host.split(".").first.to_s.capitalize
  end

  # [REQ-ITEM-006] Pre: html String. Post: SuggestedMoney (cents may be nil).
  def extract_suggested_money(html)
    candidates = collect_money_candidates(html).first(8)
    return SuggestedMoney.parse(raw_amount: nil) if candidates.empty?
    return SuggestedMoney.parse(raw_amount: nil) if conflicting_amounts?(candidates)

    pick = candidates.first
    SuggestedMoney.parse(raw_amount: pick[:amount], raw_currency: pick[:currency])
  end

  def collect_money_candidates(html)
    list = []
    og = meta_pair(html, "og:price:amount", "og:price:currency")
    list << og if og
    product = meta_pair(html, "product:price:amount", "product:price:currency")
    list << product if product
    json_ld = json_ld_offer(html)
    list << json_ld if json_ld
    list
  end

  def meta_pair(html, amount_prop, currency_prop)
    amount = extract_meta(html, amount_prop)
    return nil if amount.blank?

    { amount: amount, currency: extract_meta(html, currency_prop) }
  end

  def json_ld_offer(html)
    script = html[/<script[^>]*type=["']application\/ld\+json["'][^>]*>(.*?)<\/script>/im, 1]
    return nil if script.blank?

    data = JSON.parse(script)
    offer = isolate_offer(data)
    return nil if offer.nil?

    amount = offer["price"].to_s
    return nil if amount.blank?

    { amount: amount, currency: offer["priceCurrency"].to_s }
  rescue JSON::ParserError
    nil
  end

  def isolate_offer(data)
    return data if data.is_a?(Hash) && data["@type"].to_s == "Offer"
    return data["offers"] if data.is_a?(Hash) && data["offers"].is_a?(Hash)
    return data["offers"].first if data.is_a?(Hash) && data["offers"].is_a?(Array)

    nil
  end

  def conflicting_amounts?(candidates)
    cents = candidates.filter_map do |c|
      SuggestedMoney.parse(raw_amount: c[:amount], raw_currency: c[:currency]).cents
    end.uniq
    cents.size > 1
  end

  def download_html(uri, redirects = 0)
    raise ArgumentError, "too many redirects" if redirects > MAX_REDIRECTS

    assert_public_http_uri!(uri)
    response = nil
    Timeout.timeout(TIMEOUT_SECONDS) do
      Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: uri.scheme == "https",
        open_timeout: TIMEOUT_SECONDS,
        read_timeout: TIMEOUT_SECONDS,
        ipaddr: resolve_public_ip!(uri.host)
      ) do |http|
        request = Net::HTTP::Get.new(uri)
        request["User-Agent"] = "WishListCommunityBot/1.0"
        response = http.request(request)
      end
    end

    case response
    when Net::HTTPRedirection
      location = response["location"].to_s
      return nil if location.empty?

      download_html(ExternalUrl.new(absolute_redirect(uri, location)).uri, redirects + 1)
    when Net::HTTPSuccess
      body = response.body.to_s.byteslice(0, MAX_BYTES)
      body
    else
      nil
    end
  rescue Timeout::Error, SocketError, Errno::ECONNREFUSED, Errno::EHOSTUNREACH, OpenSSL::SSL::SSLError
    nil
  end

  def absolute_redirect(base, location)
    URI.join(base.to_s, location).to_s
  end

  def assert_public_http_uri!(uri)
    ExternalUrl.new(uri.to_s)
    raise ArgumentError, "SSRF blocked: userinfo not allowed" if uri.userinfo
  end

  def resolve_public_ip!(host)
    addrs = Addrinfo.getaddrinfo(host, nil, nil, :STREAM).first(8)
    raise ArgumentError, "SSRF blocked: no address" if addrs.empty?

    ip = IPAddr.new(addrs.first.ip_address)
    raise ArgumentError, "SSRF blocked: private address" if blocked_ip?(ip)

    ip.to_s
  end

  def blocked_ip?(ip)
    candidates = [ ip ]
    # Normalize IPv4-mapped IPv6 (e.g. ::ffff:127.0.0.1) to the embedded IPv4.
    if ip.ipv6? && ip.ipv4_mapped?
      candidates << ip.native
    end
    candidates.any? { |addr| BLOCKED_NETWORKS.any? { |net| net.include?(addr) } }
  end

  def extract_meta(html, property)
    pattern = /<meta[^>]+property=["']#{Regexp.escape(property)}["'][^>]+content=["']([^"']+)["'][^>]*>/i
    match = html.match(pattern)
    return match[1].to_s.strip if match

    pattern2 = /<meta[^>]+content=["']([^"']+)["'][^>]+property=["']#{Regexp.escape(property)}["'][^>]*>/i
    match2 = html.match(pattern2)
    match2 ? match2[1].to_s.strip : ""
  end
end
