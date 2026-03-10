# frozen_string_literal: true

# Adapt:
#   - Change `published_by` class_name if your user model has a different name
#   - Change `download_url` expiration if 1 hour is too short/long

class AppRelease < ApplicationRecord
  belongs_to :published_by, class_name: 'User'
  has_one_attached :bundle

  enum :platform, { ios: 'ios', android: 'android' }

  validates :platform, presence: true
  validates :runtime_version, presence: true
  validates :bundle_version, presence: true,
                             uniqueness: { scope: %i[platform runtime_version] },
                             numericality: { only_integer: true, greater_than: 0 }
  validates :checksum, presence: true

  scope :active, -> { where(is_active: true) }
  scope :for_platform, ->(platform) { where(platform: platform) }
  scope :for_runtime, ->(version) { where(runtime_version: version) }

  def self.latest_for(platform, runtime_version)
    active
      .for_platform(platform)
      .for_runtime(runtime_version)
      .order(bundle_version: :desc)
      .first
  end

  def self.next_bundle_version(platform, runtime_version)
    where(platform: platform, runtime_version: runtime_version)
      .maximum(:bundle_version)
      .to_i + 1
  end

  def download_url
    return unless bundle.attached?

    bundle.url(expires_in: 1.hour)
  end
end
