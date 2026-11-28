# frozen_string_literal: true

# Pundit policy for pending group co-gift memberships (accept/decline).
# Traceability: [REQ-COGIFT-002]
class GroupCoGiftMembershipPolicy < ApplicationPolicy
  def accept?
    invitee_pending?
  end

  def decline?
    invitee_pending?
  end

  private

  def invitee_pending?
    user.present? && !user.discarded? && record.present? &&
      record.user_id == user.id && record.status == GroupCoGiftMembershipStatus::PENDING
  end
end
