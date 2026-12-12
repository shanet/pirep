# frozen_string_literal: true

class AddIndexUsersPoints < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :users, :points,
              order: {points: :desc},
              name: :index_users_on_points_positive,
              where: 'points > 0',
              algorithm: :concurrently,
              if_not_exists: true
  end
end
