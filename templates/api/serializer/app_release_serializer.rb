# frozen_string_literal: true

# Adapt:
#   - Change `UserSummarySerializer` to match your user serializer name
#   - Add/remove attributes as needed

class AppReleaseSerializer < ActiveModel::Serializer
  attributes :id, :platform, :runtime_version, :bundle_version,
             :release_notes, :is_mandatory, :is_active, :checksum,
             :metadata, :download_url, :created_at, :updated_at

  belongs_to :published_by, serializer: UserSummarySerializer

  delegate :download_url, to: :object
end
