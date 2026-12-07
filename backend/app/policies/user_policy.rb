# frozen_string_literal: true

# Policy governing visibility of a User's basic @username profile card.
# Enforces anti-stalking and the "Block Wins" rule: if blocked in either direction,
# access is completely denied.
# Traceability: [REQ-BLOCK-001], [REQ-WISH-001]
class UserPolicy < ApplicationPolicy
  # [REQ-SOC-001] [REQ-AUTH-004] Permits search only when email is confirmed (O2A social lock).
  def search?
    SocialAccessGate.allows?(user, :search)
  end

  # [REQ-BLOCK-001] Permits viewing basic public @username card only if active and not blocked.
  def show?
    return false if record.nil? || record.discarded_at.present?
    return false if blocked_between?(record)

    true
  end

  # [REQ-LIFE-002] Permits a user to soft-delete their own account.
  def destroy?
    user.present? && record.is_a?(User) && user.id == record.id
  end

  # [REQ-USER-005] Permits a user to upload/replace/delete their own profile photo.
  def update_profile_photo?
    user.present? && record.is_a?(User) && user.id == record.id
  end
end
