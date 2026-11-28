# frozen_string_literal: true

# Membership in a GroupCoGift pool.
# Traceability: [REQ-COGIFT-001]
class GroupCoGiftMembership < ApplicationRecord
  belongs_to :group_co_gift
  belongs_to :user

  validates :status, presence: true
  validates :can_invite, inclusion: { in: [ true, false ] }
  validate :status_must_be_allowed
  validate :accepted_soft_max

  # [REQ-COGIFT-001]
  def status_vo
    GroupCoGiftMembershipStatus.new(status)
  end

  private

  def status_must_be_allowed
    GroupCoGiftMembershipStatus.new(status)
  rescue ArgumentError
    errors.add(:status, :invalid)
  end

  def accepted_soft_max
    return unless status == GroupCoGiftMembershipStatus::ACCEPTED
    return if group_co_gift.nil?

    count = group_co_gift.memberships.where(status: GroupCoGiftMembershipStatus::ACCEPTED).where.not(id: id).limit(GroupCoGift::MAX_ACCEPTED_MEMBERS + 1).count
    return if count < GroupCoGift::MAX_ACCEPTED_MEMBERS

    errors.add(:base, "accepted membership soft max exceeded")
  end
end
