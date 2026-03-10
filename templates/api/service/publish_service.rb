# frozen_string_literal: true

# Adapt:
#   - Change the base class if your service objects use a different pattern
#   - The service expects `success(result:)` and `failure(error)` methods
#     from the base class. Adjust to your conventions.

module AppReleases
  class PublishService < ApplicationService
    def initialize(user:, params:)
      super()
      @user = user
      @params = params
    end

    def call
      return if validate_params

      save_release
    end

    private

    def validate_params
      return failure('platform is required') if platform.blank?
      return failure('runtime_version is required') if runtime_version.blank?
      return failure('bundle file is required') if bundle.blank?

      failure('invalid platform') unless AppRelease.platforms.key?(platform)
    end

    def save_release
      release = build_release
      release.bundle.attach(bundle)

      if release.save
        success(result: release)
      else
        failure(release.errors.full_messages)
      end
    end

    def platform
      @params[:platform]
    end

    def runtime_version
      @params[:runtime_version]
    end

    def bundle
      @params[:bundle]
    end

    def build_release
      AppRelease.new(
        platform: platform,
        runtime_version: runtime_version,
        bundle_version: AppRelease.next_bundle_version(platform, runtime_version),
        release_notes: @params[:release_notes],
        is_mandatory: @params.fetch(:is_mandatory, true),
        checksum: compute_checksum,
        published_by: @user,
        metadata: build_metadata
      )
    end

    def compute_checksum
      Digest::SHA256.hexdigest(bundle.read.tap { bundle.rewind })
    end

    def build_metadata
      {
        filename: bundle.original_filename,
        byte_size: bundle.size,
        content_type: bundle.content_type
      }
    end
  end
end
