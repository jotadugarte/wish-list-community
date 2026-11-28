# frozen_string_literal: true

# Pool of friends sharing one personal Reservation (group co-gifting).
# Traceability: [REQ-COGIFT-001]
class GroupCoGift < ApplicationRecord
  MAX_ACCEPTED_MEMBERS = 10

  belongs_to :reservation
  has_many :memberships, class_name: "GroupCoGiftMembership", dependent: :destroy

  validates :status, presence: true
  validate :status_must_be_allowed
  validate :reservation_must_be_personal_list

  scope :open_pools, -> { where(status: GroupCoGiftStatus::OPEN) }

  # [REQ-COGIFT-001]
  def status_vo
    GroupCoGiftStatus.new(status)
  end

  # [REQ-COGIFT-001]
  def accepted_memberships
    memberships.where(status: GroupCoGiftMembershipStatus::ACCEPTED).limit(MAX_ACCEPTED_MEMBERS)
  end

  # [REQ-COGIFT-001] Pre-condition: pool open. Post-condition: status dissolved.
  def dissolve!
    raise ArgumentError, "Pre-condition failed: pool must be open" unless status == GroupCoGiftStatus::OPEN

    transaction do
      memberships.where(status: GroupCoGiftMembershipStatus::PENDING).limit(50).find_each do |membership|
        membership.update!(status: GroupCoGiftMembershipStatus::REMOVED, can_invite: false)
      end
      update!(status: GroupCoGiftStatus::DISSOLVED)
      raise "Post-condition failed: pool must be dissolved" unless status == GroupCoGiftStatus::DISSOLVED
    end
  end


  # [REQ-COGIFT-004] O3B payload for reserver or accepted members only. Never for recipient.
  def as_api_json(viewer:)
    raise ArgumentError, "viewer required" if viewer.nil?
    return nil unless viewer_may_see_pool?(viewer)

    {
      id: id,
      reservation_id: reservation_id,
      status: status,
      label_key: "group_co_gifting.label",
      memberships: memberships.where(status: GroupCoGiftMembershipStatus::ACTIVE_FOR_ROSTER).limit(GroupCoGift::MAX_ACCEPTED_MEMBERS + 20).map { |m|
        {
          id: m.id,
          user_id: m.user_id,
          username: m.user&.username,
          status: m.status,
          can_invite: m.can_invite
        }
      }
    }
  end

  # [REQ-COGIFT-004]
  def viewer_may_see_pool?(viewer)
    return false if viewer.nil? || status != GroupCoGiftStatus::OPEN
    return true if reservation.user_id == viewer.id

    memberships.where(user_id: viewer.id, status: GroupCoGiftMembershipStatus::ACCEPTED).limit(1).exists?
  end

  # [REQ-COGIFT-004] Accepted members still in pool (for thank-you snapshot).
  def accepted_member_users
    memberships.where(status: GroupCoGiftMembershipStatus::ACCEPTED).includes(:user).limit(MAX_ACCEPTED_MEMBERS).filter_map(&:user)
  end

  private

  def status_must_be_allowed
    GroupCoGiftStatus.new(status)
  rescue ArgumentError
    errors.add(:status, :invalid)
  end

  def reservation_must_be_personal_list
    return if reservation.nil?

    wishlist = reservation.item&.wishlist
    return if wishlist.nil?

    if wishlist.activity_scoped?
      errors.add(:reservation, "must belong to a personal wishlist")
    end
  end
end

UserBlock.register_cleanup_hook(:group_co_gift_cleanup) do |blocker, blocked|
  GroupCoGift
  GroupCoGiftService.cleanup_for_block!(blocker, blocked)
end
