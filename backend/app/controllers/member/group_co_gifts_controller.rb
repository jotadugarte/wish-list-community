# frozen_string_literal: true

module Member
  # Hotwire group co-gifting create/invite (personal lists).
  # Traceability: [REQ-COGIFT-002], [REQ-MOB-001] parity
  class GroupCoGiftsController < BaseController
    rate_limit to: 20, within: 3.minutes, only: %i[create invite],
               name: "member_group_co_gifts_write",
               by: -> { current_user&.id || request.remote_ip },
               with: -> {
                 redirect_back fallback_location: member_reservations_path,
                               alert: I18n.t("api.v1.errors.rate_limited"),
                               status: :see_other
               }

    def create
      reservation = Reservation.find(params[:reservation_id])
      authorize reservation, :create?, policy_class: GroupCoGiftPolicy
      GroupCoGiftService.create_pool!(reservation: reservation, actor: current_user)
      redirect_to member_reservations_path, notice: t("group_co_gifting.started", default: "Shared gift started"), status: :see_other
    rescue GroupCoGiftService::Error => e
      skip_authorization unless @_pundit_policy_authorized
      redirect_to member_reservations_path, alert: e.message, status: :see_other
    end

    def invite
      pool = GroupCoGift.find(params[:id])
      authorize pool, :invite?
      invitee = User.kept.find(params.require(:invitee_id))
      GroupCoGiftService.invite!(pool: pool, actor: current_user, invitee: invitee)
      redirect_to member_reservations_path, notice: t("group_co_gifting.invited", default: "Invite sent"), status: :see_other
    rescue GroupCoGiftService::Error, ActiveRecord::RecordNotFound => e
      skip_authorization unless @_pundit_policy_authorized
      redirect_to member_reservations_path, alert: e.message, status: :see_other
    end
  end
end
