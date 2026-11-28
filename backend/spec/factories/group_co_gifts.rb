# frozen_string_literal: true

FactoryBot.define do
  factory :group_co_gift do
    reservation { association :reservation }
    status { "open" }
  end

  factory :group_co_gift_membership do
    group_co_gift { association :group_co_gift }
    user { association :user }
    status { "pending" }
    can_invite { false }
  end
end
