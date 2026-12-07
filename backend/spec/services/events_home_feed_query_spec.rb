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

  it "returns own + visible wishlists with event_date for the selected day (O6A/O14A)" do
    own = create(:wishlist, owner: viewer, title: "Own party", privacy_mode: "friends", event_date: today)
    accept_friends!(viewer, friend)
    friend_list = create(:wishlist, owner: friend, title: "Friend bash", privacy_mode: "friends", event_date: today)
    create(:wishlist, owner: stranger, title: "Hidden", privacy_mode: "friends", event_date: today)
    create(:wishlist, owner: viewer, title: "No date", privacy_mode: "friends", event_date: nil)
    create(:wishlist, owner: viewer, title: "Tomorrow", privacy_mode: "friends", event_date: today + 1)

    feed = described_class.call(viewer: viewer)

    titles = feed.cards.map(&:title)
    expect(titles).to eq([ "Own party", "Friend bash" ]).or eq([ "Friend bash", "Own party" ])
    expect(feed.cards.map(&:wishlist_id)).to match_array([ friend_list.id, own.id ])
  end

  it "filters to a concrete calendar date for the weekday strip (FC1/O14A)" do
    create(:wishlist, owner: viewer, title: "Mon", privacy_mode: "friends", event_date: today)
    create(:wishlist, owner: viewer, title: "Tue", privacy_mode: "friends", event_date: today + 1)

    feed = described_class.call(viewer: viewer, on_date: today)
    expect(feed.cards.map(&:title)).to eq([ "Mon" ])

    empty = described_class.call(viewer: viewer, on_date: today + 3)
    expect(empty.cards).to be_empty
    expect(empty.empty?).to be(true)
  end

  it "defaults the strip filter to today and exposes Mon-first weekday strip (O13/O15A)" do
    feed = described_class.call(viewer: viewer)
    expect(feed.selected_date).to eq(today)
    expect(feed.weekday_strip.labels_es).to eq(%w[lun mar mié jue vie sáb dom])
    expect(feed.weekday_strip.dates.first).to eq(today)
    expect(feed.weekday_strip.dates.last).to eq(today + 6)
  end

  it "respects blocks and does not invent Event AR rows (O6A)" do
    accept_friends!(viewer, friend)
    create(:wishlist, owner: friend, title: "Blocked party", privacy_mode: "friends", event_date: today)
    UserBlock.create!(blocker: viewer, blocked: friend)

    feed = described_class.call(viewer: viewer, on_date: today)
    expect(feed.cards).to be_empty
    expect(Object.const_defined?(:Event)).to eq(false)
  end

  it "caps cards at MAX_CARDS and sets truncated when more match [REQ-WISH-007]" do
    max = EventsHomeFeed::MAX_CARDS
    (max + 1).times do |i|
      create(:wishlist, owner: viewer, title: "Party #{i}", privacy_mode: "friends", event_date: today)
    end

    feed = described_class.call(viewer: viewer, on_date: today)
    expect(feed.cards.size).to eq(max)
    expect(feed.truncated?).to eq(true)
  end
end
