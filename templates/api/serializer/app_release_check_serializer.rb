# frozen_string_literal: true

# Minimal serializer for the public check endpoint.
# Only includes fields the mobile app needs to decide whether to update.

class AppReleaseCheckSerializer < ActiveModel::Serializer
  attributes :bundle_version, :download_url, :checksum,
             :is_mandatory, :release_notes

  delegate :download_url, to: :object
end
