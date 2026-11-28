# frozen_string_literal: true

class CreateGroupCoGifts < ActiveRecord::Migration[8.1]
  def change
    create_table :group_co_gifts do |t|
      t.references :reservation, null: false, foreign_key: true
      t.string :status, null: false, default: "open"
      t.timestamps
    end

    add_index :group_co_gifts, :reservation_id,
              unique: true,
              where: "status = 'open'",
              name: "index_group_co_gifts_one_open_per_reservation"

    create_table :group_co_gift_memberships do |t|
      t.references :group_co_gift, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :status, null: false, default: "pending"
      t.boolean :can_invite, null: false, default: false
      t.timestamps
    end

    add_index :group_co_gift_memberships, [ :group_co_gift_id, :user_id ],
              unique: true,
              name: "index_group_co_gift_memberships_on_pool_and_user"
  end
end
