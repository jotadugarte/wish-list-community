# frozen_string_literal: true

module Api
  module V1
    # Group co-gifting pool API (personal reservations only).
    # Traceability: [REQ-COGIFT-001]..[REQ-COGIFT-006], [REQ-ARCH-001]
    class GroupCoGiftsController < BaseController
      skip_after_action :verify_policy_scoped
      rate_limit to: 20, within: 3.minutes, only: %i[create invite accept decline authorize_invite leave remove],
                 name: "api_group_co_gifts_write",
                 by: -> { current_user&.id || request.remote_ip }, with: -> {
        render json: { error: I18n.t("api.v1.errors.rate_limited") }, status: :too_many_requests
      }

      def create
        reservation = Reservation.find(params[:reservation_id])
        authorize reservation, :create?, policy_class: GroupCoGiftPolicy
        pool = GroupCoGiftService.create_pool!(reservation: reservation, actor: current_user)
        render json: { group_co_gift: pool.as_api_json(viewer: current_user) }, status: :created
      rescue GroupCoGiftService::Error, ArgumentError, ActiveRecord::RecordInvalid => e
        skip_authorization unless @_pundit_policy_authorized
        render json: { errors: [ e.message ] }, status: :unprocessable_content
      end

      def show
        pool = GroupCoGift.find(params[:id])
        authorize pool, :show?
        render json: { group_co_gift: pool.as_api_json(viewer: current_user) }
      end

      def invite
        pool = GroupCoGift.find(params[:id])
        authorize pool, :invite?
        invitee = User.kept.find(params.require(:invitee_id))
        membership = GroupCoGiftService.invite!(pool: pool, actor: current_user, invitee: invitee)
        render json: { membership: membership_json(membership) }, status: :created
      rescue GroupCoGiftService::Error, ArgumentError, ActiveRecord::RecordNotFound => e
        skip_authorization unless @_pundit_policy_authorized
        render json: { errors: [ e.message ] }, status: :unprocessable_content
      end

      def accept
        membership = GroupCoGiftMembership.find(params[:membership_id])
        authorize membership, :accept?, policy_class: GroupCoGiftMembershipPolicy
        GroupCoGiftService.accept!(membership: membership, actor: current_user)
        render json: { membership: membership_json(membership.reload) }
      rescue GroupCoGiftService::Error => e
        skip_authorization unless @_pundit_policy_authorized
        render json: { errors: [ e.message ] }, status: :unprocessable_content
      end

      def decline
        membership = GroupCoGiftMembership.find(params[:membership_id])
        authorize membership, :decline?, policy_class: GroupCoGiftMembershipPolicy
        GroupCoGiftService.decline!(membership: membership, actor: current_user)
        render json: { membership: membership_json(membership.reload) }
      rescue GroupCoGiftService::Error => e
        skip_authorization unless @_pundit_policy_authorized
        render json: { errors: [ e.message ] }, status: :unprocessable_content
      end

      def authorize_invite
        pool = GroupCoGift.find(params[:id])
        authorize pool, :authorize_invite?
        member = User.kept.find(params.require(:member_id))
        membership = GroupCoGiftService.authorize_invite!(
          pool: pool,
          actor: current_user,
          member: member,
          can_invite: ActiveModel::Type::Boolean.new.cast(params[:can_invite])
        )
        render json: { membership: membership_json(membership) }
      rescue GroupCoGiftService::Error, ActiveRecord::RecordNotFound => e
        render json: { errors: [ e.message ] }, status: :unprocessable_content
      end

      def leave
        pool = GroupCoGift.find(params[:id])
        authorize pool, :leave?
        membership = GroupCoGiftService.leave!(pool: pool, actor: current_user)
        render json: { membership: membership_json(membership) }
      rescue GroupCoGiftService::Error => e
        render json: { errors: [ e.message ] }, status: :unprocessable_content
      end

      def remove
        pool = GroupCoGift.find(params[:id])
        authorize pool, :remove?
        member = User.kept.find(params.require(:member_id))
        membership = GroupCoGiftService.remove!(pool: pool, actor: current_user, member: member)
        render json: { membership: membership_json(membership) }
      rescue GroupCoGiftService::Error, ActiveRecord::RecordNotFound => e
        render json: { errors: [ e.message ] }, status: :unprocessable_content
      end

      private

      def membership_json(membership)
        {
          id: membership.id,
          group_co_gift_id: membership.group_co_gift_id,
          user_id: membership.user_id,
          status: membership.status,
          can_invite: membership.can_invite
        }
      end
    end
  end
end
