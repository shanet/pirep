# frozen_string_literal: true

class AddIndexAirportsIcaoCode < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :airports, :icao_code,
              algorithm: :concurrently,
              if_not_exists: true
  end
end
