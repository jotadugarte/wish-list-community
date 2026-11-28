# frozen_string_literal: true

# Notification fan-out for group co-gifting (never to wishlist owner/recipient).
# Traceability: [REQ-COGIFT-006], [REQ-NOTIF-001], O6A
class GroupCoGiftNotifier
  MAX_RECIPIENTS = 20

  EVENT_KEYS = %w[
    group_co_gift.invited
    group_co_gift.accepted
    group_co_gift.declined
    group_co_gift.joined
    group_co_gift.left
    group_co_gift.removed
    group_co_gift.extended
    group_co_gift.canceled
    group_co_gift.purchased
    group_co_gift.delivered
    group_co_gift.received
    group_co_gift.grace_started
    group_co_gift.auto_released
    group_co_gift.thank_you
  ].freeze

  def self.notify!(users:, event_key:, title:, body: nil, payload: {}, exclude_user_ids: [])
    raise ArgumentError, "event_key required" if event_key.blank?
    exclude = Array(exclude_user_ids).compact
    Array(users).first(MAX_RECIPIENTS).each do |user|
      next if user.nil? || user.discarded?
      next if exclude.include?(user.id)

      I18n.with_locale(user.locale.presence || I18n.default_locale) do
        NotificationDispatcher.dispatch!(
          user: user,
          event_key: event_key,
          title: title,
          body: body,
          payload: payload
        )
      end
    end
  end

  # [REQ-COGIFT-006] Fan-out to reserver + accepted members; always exclude recipient.
  def self.notify_pool_event!(pool:, event_key:, actor: nil, include_actor: true, extra_users: [])
    return if pool.nil?

    reservation = pool.reservation
    return if reservation.nil?

    owner_id = reservation.item.wishlist.owner_id
    recipients = pool_members(pool) + [ reservation.user ] + Array(extra_users)
    exclude = [ owner_id ]
    exclude << actor.id if actor && !include_actor
    key = event_key.to_s.sub(/\Agroup_co_gift\./, "")
    notify!(
      users: recipients,
      event_key: event_key,
      title: I18n.t("notifications.group_co_gift.#{key}.title", default: event_key),
      body: I18n.t("notifications.group_co_gift.#{key}.body", default: ""),
      payload: { group_co_gift_id: pool.id, reservation_id: reservation.id },
      exclude_user_ids: exclude
    )
  end

  def self.pool_members(pool)
    return [] if pool.nil?

    pool.accepted_member_users
  end

  def self.thank_you_recipients(pool)
    pool_members(pool)
  end
end
