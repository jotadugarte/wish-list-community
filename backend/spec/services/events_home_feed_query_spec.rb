# frozen_string_literal: true

require "rails_helper"

# [REQ-WISH-002] [REQ-WISH-007] O6A / O14A / FC1 — events home feed from wishlists.event_date.
RSpec.describe EventsHomeFeedQuery, type: :service do
  include ActiveSupport::Testing::TimeHelpers

  let(:viewer) { create(:user, username: "feed_viewer") }
  let(:friend) { create(:user, username: "feed_friend") }
  let(:stranger) { create(:user, username: "feed_stranger") }
  let(:today) { Date.new(2026, 12, 7) } # Monday

  def accept_friends!(a, b)
    Friendship.create!(requester: a, addressee: b, status: "accepted")
  end

  around do |example|
    travel_to(Time.zone.local(2026, 12, 7, 12, 0, 0)) { example.run }
  end

  it "returns own + visible upcoming wishlists with event_date (O6A/O14A)" do
    own = create(:wishlist, owner: viewer, title: "Own party", privacy_mode: "friends", event_date: today)
    accept_friends!(viewer, friend)
    friend_list = create(:wishlist, owner: friend, title: "Friend bash", privacy_mode: "friends", event_date: today)
    create(:wishlist, owner: stranger, title: "Hidden", privacy_mode: "friends", event_date: today)
    create(:wishlist, owner: viewer, title: "No date", privacy_mode: "friends", event_date: nil)
    tomorrow = create(:wishlist, owner: viewer, title: "Tomorrow", privacy_mode: "friends", event_date: today + 1)
    create(:wishlist, owner: viewer, title: "Yesterday", privacy_mode: "friends", event_date: today - 1)

    feed = described_class.call(viewer: viewer)

    expect(feed.cards.map(&:wishlist_id)).to eq([ own.id, friend_list.id, tomorrow.id ])
      .or eq([ friend_list.id, own.id, tomorrow.id ])
  end

  it "ignores on_date for filtering; strip highlights today only (decorative) [REQ-WISH-007]" do
    create(:wishlist, owner: viewer, title: "Mon", privacy_mode: "friends", event_date: today)
    create(:wishlist, owner: viewer, title: "Tue", privacy_mode: "friends", event_date: today + 1)

    feed = described_class.call(viewer: viewer, on_date: today + 3)
    expect(feed.selected_date).to eq(today)
    expect(feed.cards.map(&:title)).to eq([ "Mon", "Tue" ])
  end

  it "exposes Mon-first 7-day strip with today as selected_date (O13/O15A)" do
    feed = described_class.call(viewer: viewer)
    expect(feed.selected_date).to eq(today)
    expect(feed.weekday_strip.labels_es).to eq(%w[lun mar mié jue vie sáb dom])
    expect(feed.weekday_strip.dates.size).to eq(7)
    expect(feed.weekday_strip.dates.first).to eq(today)
    expect(feed.weekday_strip.dates.last).to eq(today + 6)
  end

  it "respects blocks and does not invent Event AR rows (O6A)" do
    accept_friends!(viewer, friend)
    create(:wishlist, owner: friend, title: "Blocked party", privacy_mode: "friends", event_date: today)
    UserBlock.create!(blocker: viewer, blocked: friend)

    feed = described_class.call(viewer: viewer)
    expect(feed.cards).to be_empty
    expect(Object.const_defined?(:Event)).to eq(false)
  end

  it "caps cards at MAX_CARDS and sets truncated when more match [REQ-WISH-007]" do
    max = EventsHomeFeed::MAX_CARDS
    (max + 1).times do |i|
      create(:wishlist, owner: viewer, title: "Party #{i}", privacy_mode: "friends", event_date: today)
    end

    feed = described_class.call(viewer: viewer)
    expect(feed.cards.size).to eq(max)
    expect(feed.truncated?).to eq(true)
  end
end
