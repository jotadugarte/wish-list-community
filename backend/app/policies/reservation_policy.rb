# frozen_string_literal: true

# Pundit policy for secret reservations — create requires wishlist access; mutations reserver-only.
# Traceability: [REQ-RES-001], [REQ-RES-004], [REQ-WISH-002], [REQ-BLOCK-001]
class ReservationPolicy < ApplicationPolicy
  # [REQ-RES-004] Authenticated users may list their own reservations via Scope.
  def index?
    user.present? && !user.discarded?
  end

  # [REQ-RES-001] [REQ-WISH-002] [REQ-BLOCK-001] [REQ-ACT-001] Create when viewer may hold the item.
  def create?
    return false if user.nil? || user.discarded?
    return false if record.item.blank? || record.item.discarded?
    return false if record.item.wishlist.blank? || record.item.wishlist.discarded?
    return false if record.item.wishlist.owner_id == user.id
    return false if blocked_between?(record.item.wishlist.owner)

    wishlist = record.item.wishlist
    return ActivityVisibilityGate.can_reserve?(viewer: user, item: record.item) if wishlist.activity_scoped?

    WishlistPolicy.new(user, wishlist).show?
  end

  # [REQ-RES-001] Only the reserver may extend note/date.
  def update?
    reserver_active_hold?
  end

  # [REQ-RES-001] Only the reserver may voluntarily cancel.
  def destroy?
    reserver_active_hold?
  end

  # [REQ-GIFT-001] O6A: only the reserver on an active/grace hold may mark purchased.
  def mark_purchased?
    reserver_active_hold?
  end

  # [REQ-RES-004] [REQ-COGIFT-004] Show own holds or open pools the viewer belongs to.
  def show?
    return false if user.nil? || user.discarded? || record.nil?
    return true if record.user_id == user.id

    record.group_co_gift&.viewer_may_see_pool?(user)
  end


  class Scope < ApplicationPolicy::Scope
    MAX_SCOPE_ROWS = 500

    # [REQ-RES-004] [REQ-COGIFT-004] Own active/grace holds plus open pools where accepted.
    def resolve
      return scope.none if user.nil? || user.discarded?

      own = scope.where(user_id: user.id, status: ReservationStatus::ACTIVE_HOLD)
      pooled = scope.joins(:group_co_gift)
                    .joins("INNER JOIN group_co_gift_memberships ON group_co_gift_memberships.group_co_gift_id = group_co_gifts.id")
                    .where(group_co_gifts: { status: GroupCoGiftStatus::OPEN })
                    .where(group_co_gift_memberships: { user_id: user.id, status: GroupCoGiftMembershipStatus::ACCEPTED })
                    .where(status: ReservationStatus::ACTIVE_HOLD)
      scope.where(id: own.select(:id)).or(scope.where(id: pooled.select(:id))).limit(MAX_SCOPE_ROWS)
    end
  end

  private

  def reserver_active_hold?
    user.present? && !user.discarded? && record.present? && record.user_id == user.id &&
      ReservationStatus::ACTIVE_HOLD.include?(record.status)
  end
end
