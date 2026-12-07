# frozen_string_literal: true

module Member
  # Chooses a wishlist before creating an item (FC3). Fleshed out in Agregar steps.
  # Traceability: [REQ-WISH-001] O10A/FC3
  class GiftPickersController < BaseController
    def new
      skip_authorization
      @wishlists = policy_scope(Wishlist).where(owner_id: current_user.id).limit(100)
    end
  end
end
