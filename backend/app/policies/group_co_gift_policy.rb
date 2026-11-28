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

  def invite?
    show_open?
  end

  def accept?
    user.present? && !user.discarded?
  end

  def decline?
    accept?
  end

  def authorize_invite?
    return false if user.nil? || record.nil?

    record.reservation.user_id == user.id && record.status == "open"
  end

  def leave?
    show_open?
  end

  def remove?
    authorize_invite?
  end

  private

  def show_open?
    show? && record.status == "open"
  end
end
