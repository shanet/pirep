# frozen_string_literal: true

# The restrictions and permission landing rights types were merged into restricted. Update any lingering old values, including in
# airport versions, so that reifying old versions doesn't fail on the no longer valid enum values.
class MigrateLegacyAirportLandingRights < ActiveRecord::Migration[8.1]
  LEGACY_VALUES = "('restrictions', 'permission')"

  def up
    safety_assured do
      execute <<~SQL.squish
        UPDATE airports SET landing_rights = 'restricted' WHERE landing_rights IN #{LEGACY_VALUES}
      SQL

      execute <<~SQL.squish
        UPDATE versions SET object = jsonb_set(object, '{landing_rights}', '"restricted"')
        WHERE item_type = 'Airport' AND object->>'landing_rights' IN #{LEGACY_VALUES}
      SQL

      # Object changes are stored as [previous, new] pairs
      [0, 1].each do |index|
        execute <<~SQL.squish
          UPDATE versions SET object_changes = jsonb_set(object_changes, '{landing_rights,#{index}}', '"restricted"')
          WHERE item_type = 'Airport' AND object_changes->'landing_rights'->>#{index} IN #{LEGACY_VALUES}
        SQL
      end
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
