# frozen_string_literal: true

# Copy this file to db/migrate/ with a proper timestamp prefix:
#   cp create_app_releases.rb db/migrate/$(date +%Y%m%d%H%M%S)_create_app_releases.rb
#
# Adapt:
#   - If not using UUID primary keys, remove `id: :uuid` and `type: :uuid`
#   - If your users table has a different name, update the foreign_key reference

class CreateAppReleases < ActiveRecord::Migration[8.0]
  def change
    create_app_releases_table
    add_release_indexes
  end

  private

  def create_app_releases_table # rubocop:disable Metrics/MethodLength
    create_table :app_releases, id: :uuid do |t|
      t.string :platform, null: false
      t.string :runtime_version, null: false
      t.integer :bundle_version, null: false
      t.text :release_notes
      t.boolean :is_mandatory, null: false, default: true
      t.boolean :is_active, null: false, default: true
      t.string :checksum, null: false
      t.jsonb :metadata, null: false, default: {}
      t.references :published_by, null: false, type: :uuid,
                                  foreign_key: { to_table: :users }
      t.timestamps
    end
  end

  def add_release_indexes
    add_index :app_releases, :platform
    add_index :app_releases, :runtime_version
    add_index :app_releases, %i[platform runtime_version bundle_version],
              unique: true, name: 'idx_app_releases_unique_version'
    add_index :app_releases, :is_active
  end
end
