# frozen_string_literal: true

# Participant invite/accept/decline/leave record for an Activity.
# Traceability: [REQ-ACT-001], [REQ-ACT-006]
class ActivityParticipant < ApplicationRecord
  STATUSES = ParticipantStatus::ALLOWED

  belongs_to :activity
  belongs_to :user

  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :user_id, uniqueness: { scope: :activity_id }

  before_update :guard_hide_received_gift_tip_immutability!

  # [REQ-ACT-001] Invites a user into the activity as pending (reactivates declined/left rows).
  def self.invite!(activity:, user:, actor:)
    raise ArgumentError, "Pre-condition failed: activity required" if activity.nil?
    raise ArgumentError, "Pre-condition failed: user required" if user.nil?
    raise ArgumentError, "Pre-condition failed: actor required" if actor.nil?
    raise ArgumentError, "Pre-condition failed: activity must be open" if activity.cancelled? || activity.sealed?

    existing = find_by(activity: activity, user: user)
    if existing.present?
      raise ArgumentError, "Pre-condition failed: user already invited or accepted" if %w[invited accepted].include?(existing.status)

      existing.update!(status: "invited", accepted_at: nil, left_at: nil, co_organizer: false)
      raise "Post-condition failed: invite must be invited" unless existing.status == "invited"
      return existing
    end

    participant = create!(activity: activity, user: user, status: "invited", co_organizer: false)
    raise "Post-condition failed: invite must be invited" unless participant.status == "invited"

    participant
  end

  # [REQ-ACT-001] [REQ-ACT-006] Accepts a pending invitation; optional join-time tip opt-out.
  def accept!(hide_received_gift_tip: false)
    raise ArgumentError, "Pre-condition failed: must be invited" unless status == "invited"

    hide = ActiveModel::Type::Boolean.new.cast(hide_received_gift_tip) || false
    @allow_hide_received_gift_tip_write = true
    transaction do
      update!(status: "accepted", accepted_at: Time.current, hide_received_gift_tip: hide)
      freeze_money_settings_if_first_invitee_accept!
      ActivityWishlistEnsureService.ensure_for_participant!(participant: self)
    end
    raise "Post-condition failed: status must be accepted" unless status == "accepted"
    raise "Post-condition failed: activity wishlist must exist" unless Wishlist.kept.exists?(activity_id: activity_id, owner_id: user_id)
    raise "Post-condition failed: tip opt-out must match join choice" unless self.hide_received_gift_tip == hide
    ActivityNotifier.accepted!(activity: activity, participant: self, actor: user)

    self
  ensure
    @allow_hide_received_gift_tip_write = false
  end

  # [REQ-ACT-001] Expires pending invites when the activity seals (draw / Arrancar).
  def self.expire_pending_invites!(activity)
    raise ArgumentError, "Pre-condition failed: activity required" if activity.nil?

    where(activity: activity, status: ParticipantStatus.new("invited").value).limit(500).find_each do |participant|
      participant.update!(status: ParticipantStatus.new("declined").value)
    end
    raise "Post-condition failed: pending invites must be cleared" if where(activity: activity, status: "invited").exists?
  end

  def status_vo
    ParticipantStatus.new(status)
  end

  # [REQ-ACT-001] Declines a pending invitation.
  def decline!
    raise ArgumentError, "Pre-condition failed: must be invited" unless status == "invited"

    update!(status: "declined")
    raise "Post-condition failed: status must be declined" unless status == "declined"
    ActivityNotifier.declined!(activity: activity, actor: user)

    self
  end

  # [REQ-ACT-001] Leaves an accepted participation while the activity is unsealed.
  def leave!
    raise ArgumentError, "Pre-condition failed: must be accepted" unless status == "accepted"
    raise ArgumentError, "Pre-condition failed: activity must be unsealed for free leave" if activity.sealed?

    mark_left!
    self
  end

  # [REQ-BLOCK-001] [REQ-ACT-003] Forced removal (block/dropout) even after seal.
  def force_leave!(require_cure: false)
    return self if status == "left"

    transaction do
      mark_left!
      activity.require_dropout_recovery! if require_cure && activity.sealed? && activity.secret_santa?
    end

    self
  end

  private

  # [REQ-ACT-006] [O7A] Tip opt-out is join/create-time only.
  def guard_hide_received_gift_tip_immutability!
    return unless will_save_change_to_hide_received_gift_tip?
    return if @allow_hide_received_gift_tip_write
    return if status_in_database.nil?

    if status_in_database == "accepted" || accepted_at_in_database.present?
      raise ArgumentError, "Pre-condition failed: hide_received_gift_tip immutable after join"
    end
  end

  def mark_left!
    update!(status: "left", left_at: Time.current, co_organizer: false)
    ActivityParticipationCleanup.cleanup_leaving_participant!(
      activity: activity,
      user: user,
      actor: user
    )
    raise "Post-condition failed: status must be left" unless status == "left"
  end

  def freeze_money_settings_if_first_invitee_accept!
    return if user_id == activity.creator_id

    activity.freeze_money_settings!
  end
end

# [REQ-BLOCK-001] [REQ-ACT-003] Block Wins removes both users from shared activities (FC1A).
UserBlock.register_cleanup_hook(:activity_block_wins) do |blocker, blocked|
  ::ActivityParticipant
  ::Activity
  max_rows = 500
  participant_rows = ActivityParticipant
                     .where(user_id: [ blocker.id, blocked.id ], status: %w[invited accepted])
                     .limit(max_rows)
                     .to_a
  activity_ids = participant_rows.map(&:activity_id).uniq
  activity_ids.first(max_rows).each do |activity_id|
    activity = Activity.find_by(id: activity_id)
    next if activity.nil? || activity.cancelled?

    affected = ActivityParticipant.where(activity_id: activity_id, user_id: [ blocker.id, blocked.id ])
                                  .where(status: %w[invited accepted])
                                  .limit(max_rows)
    affected.each do |participant|
      # [REQ-ACT-003] Cure only when an accepted sealed Secret Santa participant is removed.
      require_cure = participant.status == "accepted" && activity.sealed? && activity.secret_santa?
      participant.force_leave!(require_cure: require_cure)
    end
  end
end
