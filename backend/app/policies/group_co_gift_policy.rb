# frozen_string_literal: true

# Pundit policy for group co-gifting pools.
# Traceability: [REQ-COGIFT-001], [REQ-COGIFT-002], [REQ-COGIFT-004]
class GroupCoGiftPolicy < ApplicationPolicy
  def create?
    user.present? && !user.discarded? && record.is_a?(Reservation) && record.user_id == user.id
  end

  def show?
    return false if user.nil? || user.discarded? || record.nil?

    record.viewer_may_see_pool?(user)
  end

  # [REQ-COGIFT-002] O2 — reserver or accepted member with can_invite.
  def invite?
    return false unless show_open?

    return true if record.reservation.user_id == user.id

    record.memberships.where(user_id: user.id, status: GroupCoGiftMembershipStatus::ACCEPTED, can_invite: true).limit(1).exists?
  end

  def authorize_invite?
    return false if user.nil? || record.nil?

    record.reservation.user_id == user.id && record.status == GroupCoGiftStatus::OPEN
  end

  # [REQ-COGIFT-003] O5A — accepted non-reserver members only.
  def leave?
    return false unless show_open?
    return false if record.reservation.user_id == user.id

    record.memberships.where(user_id: user.id, status: GroupCoGiftMembershipStatus::ACCEPTED).limit(1).exists?
  end

  def remove?
    authorize_invite?
  end

  private

  def show_open?
    show? && record.status == GroupCoGiftStatus::OPEN
  end
end
