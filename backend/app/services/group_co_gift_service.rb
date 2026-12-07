# frozen_string_literal: true

# Creates and manages group co-gifting pools on personal reservations.
# Traceability: [REQ-COGIFT-001], [REQ-COGIFT-002], [REQ-COGIFT-003]
class GroupCoGiftService
  class Error < StandardError; end

  # [REQ-COGIFT-002] FC1B Pre-condition: actor owns active/grace reservation on personal list.
  # Post-condition: returns open GroupCoGift.
  def self.create_pool!(reservation:, actor:)
    raise Error, "reservation required" if reservation.nil?
    raise Error, "actor required" if actor.nil? || actor.discarded?
    raise Error, "only reserver may create pool" unless reservation.user_id == actor.id
    assert_invite_window!(reservation)
    assert_personal!(reservation)

    GroupCoGift.transaction do
      pool = GroupCoGift.create!(reservation: reservation, status: GroupCoGiftStatus::OPEN)
      raise "Post-condition failed: pool must be open" unless pool.persisted? && pool.status == GroupCoGiftStatus::OPEN

      pool
    end
  end

  # [REQ-COGIFT-002] O2 hybrid invite.
  def self.invite!(pool:, actor:, invitee:)
    raise Error, "pool required" if pool.nil? || pool.status != GroupCoGiftStatus::OPEN
    raise Error, "invitee required" if invitee.nil? || invitee.discarded?
    assert_invite_window!(pool.reservation)
    assert_can_invite!(pool: pool, actor: actor)
    assert_invitee_eligible!(pool: pool, invitee: invitee)

    GroupCoGiftMembership.transaction do
      membership = pool.memberships.find_or_initialize_by(user_id: invitee.id)
      raise Error, "already a member" if membership.persisted? && GroupCoGiftMembershipStatus::ACTIVE_FOR_ROSTER.include?(membership.status)

      membership.status = GroupCoGiftMembershipStatus::PENDING
      membership.can_invite = false
      membership.save!
      raise "Post-condition failed: membership pending" unless membership.status == GroupCoGiftMembershipStatus::PENDING

      owner_id = pool.reservation.item.wishlist.owner_id
      GroupCoGiftNotifier.notify!(
        users: [ invitee ],
        event_key: "group_co_gift.invited",
        title: I18n.t("notifications.group_co_gift.invited.title", default: "Co-Gifting invite"),
        body: I18n.t("notifications.group_co_gift.invited.body", default: "You were invited to a Co-Gifting pool."),
        payload: { group_co_gift_id: pool.id, membership_id: membership.id },
        exclude_user_ids: [ owner_id ]
      )
      membership
    end
  end

  # [REQ-COGIFT-002]
  def self.accept!(membership:, actor:)
    raise Error, "membership required" if membership.nil?
    raise Error, "only invitee may accept" unless membership.user_id == actor&.id
    raise Error, "not pending" unless membership.status == GroupCoGiftMembershipStatus::PENDING
    assert_invite_window!(membership.group_co_gift.reservation)

    membership.update!(status: GroupCoGiftMembershipStatus::ACCEPTED)
    raise "Post-condition failed: accepted" unless membership.status == GroupCoGiftMembershipStatus::ACCEPTED

    GroupCoGiftNotifier.notify_pool_event!(
      pool: membership.group_co_gift,
      event_key: "group_co_gift.accepted",
      actor: actor,
      include_actor: false
    )
    GroupCoGiftNotifier.notify_pool_event!(
      pool: membership.group_co_gift,
      event_key: "group_co_gift.joined",
      actor: actor,
      include_actor: false
    )
    membership
  end

  # [REQ-COGIFT-002]
  def self.decline!(membership:, actor:)
    raise Error, "membership required" if membership.nil?
    raise Error, "only invitee may decline" unless membership.user_id == actor&.id
    raise Error, "not pending" unless membership.status == GroupCoGiftMembershipStatus::PENDING

    membership.update!(status: GroupCoGiftMembershipStatus::DECLINED, can_invite: false)
    raise "Post-condition failed: declined" unless membership.status == GroupCoGiftMembershipStatus::DECLINED

    GroupCoGiftNotifier.notify_pool_event!(
      pool: membership.group_co_gift,
      event_key: "group_co_gift.declined",
      actor: actor,
      include_actor: false
    )
    membership
  end

  # [REQ-COGIFT-002] O2 — only reservation owner authorizes can_invite.
  def self.authorize_invite!(pool:, actor:, member:, can_invite:)
    raise Error, "pool required" if pool.nil?
    raise Error, "only reserver may authorize invite" unless pool.reservation.user_id == actor&.id

    membership = pool.memberships.find_by!(user_id: member.id)
    raise Error, "member must be accepted" unless membership.status == GroupCoGiftMembershipStatus::ACCEPTED

    membership.update!(can_invite: !!can_invite)
    membership
  end

  # [REQ-COGIFT-003] O5A member leave.
  def self.leave!(pool:, actor:)
    raise Error, "pool required" if pool.nil? || pool.status != GroupCoGiftStatus::OPEN
    membership = pool.memberships.find_by(user_id: actor&.id, status: GroupCoGiftMembershipStatus::ACCEPTED)
    raise Error, "not an accepted member" if membership.nil?

    membership.update!(status: GroupCoGiftMembershipStatus::LEFT, can_invite: false)
    GroupCoGiftNotifier.notify_pool_event!(
      pool: pool,
      event_key: "group_co_gift.left",
      actor: actor,
      include_actor: false
    )
    membership
  end

  # [REQ-COGIFT-003] O5A reserver removes member or cancels pending.
  def self.remove!(pool:, actor:, member:)
    raise Error, "only reserver may remove" unless pool&.reservation&.user_id == actor&.id

    membership = pool.memberships.find_by!(user_id: member.id)
    raise Error, "cannot remove this status" unless GroupCoGiftMembershipStatus::ACTIVE_FOR_ROSTER.include?(membership.status)

    membership.update!(status: GroupCoGiftMembershipStatus::REMOVED, can_invite: false)
    GroupCoGiftNotifier.notify!(
      users: [ member, pool.reservation.user ],
      event_key: "group_co_gift.removed",
      title: I18n.t("notifications.group_co_gift.removed.title", default: "Removed from Co-Gifting"),
      body: I18n.t("notifications.group_co_gift.removed.body", default: ""),
      payload: { group_co_gift_id: pool.id, membership_id: membership.id },
      exclude_user_ids: [ pool.reservation.item.wishlist.owner_id, actor.id ]
    )
    membership
  end

  # [REQ-COGIFT-003] Dissolve open pool (hold ended / María↔Ana).
  def self.dissolve!(pool:, event_key: nil)
    return if pool.nil? || pool.status != GroupCoGiftStatus::OPEN

    GroupCoGiftNotifier.notify_pool_event!(pool: pool, event_key: event_key) if event_key.present?
    pool.dissolve!
  end


  # [REQ-COGIFT-003] Dissolve open pool attached to reservation if any.
  def self.dissolve_for_reservation!(reservation, event_key: nil)
    return if reservation.nil?

    pool = GroupCoGift.open_pools.find_by(reservation_id: reservation.id)
    dissolve!(pool: pool, event_key: event_key)
  end

  # [REQ-COGIFT-003] [REQ-BLOCK-001] Block Wins: dissolve if reserver↔owner; else remove memberships for blocked pair.
  def self.cleanup_for_block!(user_a, user_b)
    raise ArgumentError, "users required" if user_a.nil? || user_b.nil?

    ids = [ user_a.id, user_b.id ]
    GroupCoGift.open_pools.includes(reservation: { item: :wishlist }, memberships: []).limit(200).find_each do |pool|
      reservation = pool.reservation
      next if reservation.nil?

      owner_id = reservation.item.wishlist.owner_id
      reserver_id = reservation.user_id
      if ids.include?(reserver_id) && ids.include?(owner_id)
        dissolve!(pool: pool)
        next
      end

      pool.memberships.where(user_id: ids, status: GroupCoGiftMembershipStatus::ACTIVE_FOR_ROSTER).limit(20).find_each do |membership|
        other_id = membership.user_id
        pair_touches = (ids.include?(reserver_id) && ids.include?(other_id)) ||
                       (ids.include?(owner_id) && ids.include?(other_id))
        next unless pair_touches

        membership.update!(status: GroupCoGiftMembershipStatus::REMOVED, can_invite: false)
      end
    end
  end

  def self.assert_invite_window!(reservation)
    raise Error, "reservation required" if reservation.nil?
    unless ReservationStatus::ACTIVE_HOLD.include?(reservation.status)
      raise Error, "invite window requires active or expired_grace reservation"
    end
  end
  private_class_method :assert_invite_window!

  def self.assert_personal!(reservation)
    wishlist = reservation.item&.wishlist
    raise Error, "wishlist required" if wishlist.nil?
    raise Error, "activity-scoped lists cannot use group co-gifting" if wishlist.activity_scoped?
  end
  private_class_method :assert_personal!

  def self.assert_can_invite!(pool:, actor:)
    return if pool.reservation.user_id == actor.id

    membership = pool.memberships.find_by(user_id: actor.id, status: GroupCoGiftMembershipStatus::ACCEPTED, can_invite: true)
    raise Error, "actor cannot invite" if membership.nil?
  end
  private_class_method :assert_can_invite!

  def self.assert_invitee_eligible!(pool:, invitee:)
    raise Error, "cannot invite reserver" if invitee.id == pool.reservation.user_id
    raise Error, "cannot invite wishlist owner" if invitee.id == pool.reservation.item.wishlist.owner_id

    wishlist = pool.reservation.item.wishlist
    unless WishlistPolicy.new(invitee, wishlist).show?
      raise Error, "invitee lacks list access"
    end
  end
  private_class_method :assert_invitee_eligible!
end
