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
      raise "Post-condition failed: pool must be open" unless pool.persisted? && pool.status == "open"

      pool
    end
  end

  # [REQ-COGIFT-002] O2 hybrid invite.
  def self.invite!(pool:, actor:, invitee:)
    raise Error, "pool required" if pool.nil? || pool.status != "open"
    raise Error, "invitee required" if invitee.nil? || invitee.discarded?
    assert_invite_window!(pool.reservation)
    assert_can_invite!(pool: pool, actor: actor)
    assert_invitee_eligible!(pool: pool, invitee: invitee)

    GroupCoGiftMembership.transaction do
      membership = pool.memberships.find_or_initialize_by(user_id: invitee.id)
      raise Error, "already a member" if membership.persisted? && %w[pending accepted].include?(membership.status)

      membership.status = "pending"
      membership.can_invite = false
      membership.save!
      raise "Post-condition failed: membership pending" unless membership.status == "pending"

      owner_id = pool.reservation.item.wishlist.owner_id
      GroupCoGiftNotifier.notify!(
        users: [invitee],
        event_key: "group_co_gift.invited",
        title: I18n.t("notifications.group_co_gift.invited.title", default: "Shared gift invite"),
        body: I18n.t("notifications.group_co_gift.invited.body", default: "You were invited to a shared gift."),
        payload: { group_co_gift_id: pool.id, membership_id: membership.id },
        exclude_user_ids: [owner_id]
      )
      membership
    end
  end

  # [REQ-COGIFT-002]
  def self.accept!(membership:, actor:)
    raise Error, "membership required" if membership.nil?
    raise Error, "only invitee may accept" unless membership.user_id == actor&.id
    raise Error, "not pending" unless membership.status == "pending"
    assert_invite_window!(membership.group_co_gift.reservation)

    membership.update!(status: "accepted")
    raise "Post-condition failed: accepted" unless membership.status == "accepted"

    membership
  end

  # [REQ-COGIFT-002]
  def self.decline!(membership:, actor:)
    raise Error, "membership required" if membership.nil?
    raise Error, "only invitee may decline" unless membership.user_id == actor&.id
    raise Error, "not pending" unless membership.status == "pending"

    membership.update!(status: "declined", can_invite: false)
    raise "Post-condition failed: declined" unless membership.status == "declined"

    membership
  end

  # [REQ-COGIFT-002] O2 — only reservation owner authorizes can_invite.
  def self.authorize_invite!(pool:, actor:, member:, can_invite:)
    raise Error, "pool required" if pool.nil?
    raise Error, "only reserver may authorize invite" unless pool.reservation.user_id == actor&.id

    membership = pool.memberships.find_by!(user_id: member.id)
    raise Error, "member must be accepted" unless membership.status == "accepted"

    membership.update!(can_invite: !!can_invite)
    membership
  end

  # [REQ-COGIFT-003] O5A member leave.
  def self.leave!(pool:, actor:)
    raise Error, "pool required" if pool.nil? || pool.status != "open"
    membership = pool.memberships.find_by(user_id: actor&.id, status: "accepted")
    raise Error, "not an accepted member" if membership.nil?

    membership.update!(status: "left", can_invite: false)
    membership
  end

  # [REQ-COGIFT-003] O5A reserver removes member or cancels pending.
  def self.remove!(pool:, actor:, member:)
    raise Error, "only reserver may remove" unless pool&.reservation&.user_id == actor&.id

    membership = pool.memberships.find_by!(user_id: member.id)
    raise Error, "cannot remove this status" unless %w[pending accepted].include?(membership.status)

    membership.update!(status: "removed", can_invite: false)
    membership
  end

  # [REQ-COGIFT-003] Dissolve open pool (hold ended / María↔Ana).
  def self.dissolve!(pool:)
    return if pool.nil? || pool.status != "open"

    pool.dissolve!
  end


  # [REQ-COGIFT-003] Dissolve open pool attached to reservation if any.
  def self.dissolve_for_reservation!(reservation)
    return if reservation.nil?

    pool = GroupCoGift.open_pools.find_by(reservation_id: reservation.id)
    dissolve!(pool: pool)
  end

  # [REQ-COGIFT-003] [REQ-BLOCK-001] Block Wins: dissolve if reserver↔owner; else remove memberships for blocked pair.
  def self.cleanup_for_block!(user_a, user_b)
    raise ArgumentError, "users required" if user_a.nil? || user_b.nil?

    ids = [user_a.id, user_b.id]
    GroupCoGift.open_pools.includes(reservation: { item: :wishlist }, memberships: []).limit(200).find_each do |pool|
      reservation = pool.reservation
      next if reservation.nil?

      owner_id = reservation.item.wishlist.owner_id
      reserver_id = reservation.user_id
      if ids.include?(reserver_id) && ids.include?(owner_id)
        dissolve!(pool: pool)
        next
      end

      pool.memberships.where(user_id: ids, status: %w[pending accepted]).limit(20).find_each do |membership|
        other_id = membership.user_id
        pair_touches = (ids.include?(reserver_id) && ids.include?(other_id)) ||
                       (ids.include?(owner_id) && ids.include?(other_id))
        next unless pair_touches

        membership.update!(status: "removed", can_invite: false)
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

    membership = pool.memberships.find_by(user_id: actor.id, status: "accepted", can_invite: true)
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
