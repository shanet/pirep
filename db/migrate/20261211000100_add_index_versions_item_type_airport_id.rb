# frozen_string_literal: true

class AddIndexVersionsItemTypeAirportId < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :versions, [:item_type, :airport_id],
              algorithm: :concurrently,
              if_not_exists: true
  end
end
