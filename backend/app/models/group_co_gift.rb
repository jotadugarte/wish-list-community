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
    memberships.where(status: "accepted").limit(MAX_ACCEPTED_MEMBERS)
  end

  # [REQ-COGIFT-001] Pre-condition: pool open. Post-condition: status dissolved.
  def dissolve!
    raise ArgumentError, "Pre-condition failed: pool must be open" unless status == GroupCoGiftStatus::OPEN

    transaction do
      memberships.where(status: "pending").limit(50).find_each do |membership|
        membership.update!(status: "removed", can_invite: false)
      end
      update!(status: GroupCoGiftStatus::DISSOLVED)
      raise "Post-condition failed: pool must be dissolved" unless status == GroupCoGiftStatus::DISSOLVED
    end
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
