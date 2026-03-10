# frozen_string_literal: true

# Adapt:
#   - Change the module namespace to match your project (e.g., Api::V1, Api::V2)
#   - Change the base controller class if different
#   - Update `pagination_meta` if using a different pagination gem
#   - Update `render_missing_param` / `render_service_errors` to match your error format

module Api
  module V1
    class AppReleasesController < BaseController
      skip_before_action :authenticate_user!, only: %i[check manifest]

      # Expo-updates manifest endpoint (protocol v0)
      # Called automatically by expo-updates on app launch.
      # Reads platform and runtime version from expo-specific headers.
      def manifest
        platform = expo_header('platform')
        runtime_version = expo_header('runtime-version')
        set_expo_response_headers

        return head(:bad_request) if platform.blank? || runtime_version.blank?

        release = AppRelease.latest_for(platform, runtime_version)
        return head(:no_content) unless release

        render json: build_manifest(release, platform)
      end

      # Simple check endpoint (for CLI tooling, admin dashboards, etc.)
      # Uses query params instead of headers.
      def check
        return render_missing_param('platform') if params[:platform].blank?
        return render_missing_param('runtime_version') if params[:runtime_version].blank?

        release = AppRelease.latest_for(params[:platform], params[:runtime_version])
        return head(:no_content) unless release

        render json: release, serializer: AppReleaseCheckSerializer, root: 'update'
      end

      def index
        authorize AppRelease
        render json: filtered_releases,
               each_serializer: AppReleaseSerializer,
               meta: pagination_meta(filtered_releases)
      end

      def show
        authorize app_release
        render json: app_release, serializer: AppReleaseSerializer
      end

      def create
        authorize AppRelease
        service = build_publish_service
        return render_service_errors(service) if service.failure?

        render json: service.result, serializer: AppReleaseSerializer, status: :created
      end

      def update
        authorize app_release
        if app_release.update(update_params)
          render json: app_release, serializer: AppReleaseSerializer
        else
          render json: { errors: app_release.errors.full_messages },
                 status: :unprocessable_content
        end
      end

      private

      def app_release
        @app_release ||= AppRelease.includes(:published_by, bundle_attachment: :blob)
                                   .find(params[:id])
      end

      def filtered_releases
        @filtered_releases ||= begin
          scope = AppRelease.includes(:published_by, bundle_attachment: :blob)
                            .order(created_at: :desc)
          scope = scope.for_platform(params[:platform]) if params[:platform].present?
          scope.page(params[:page]).per(params[:per_page])
        end
      end

      def build_publish_service
        AppReleases::PublishService.call(
          user: current_user,
          params: release_params
        )
      end

      def release_params
        params.permit(:platform, :runtime_version, :bundle, :release_notes, :is_mandatory)
      end

      def update_params
        params.require(:app_release).permit(:is_active, :is_mandatory, :release_notes)
      end

      def expo_header(name)
        request.headers["expo-#{name}"] || request.headers["Expo-#{name.capitalize}"]
      end

      def set_expo_response_headers
        response.headers['expo-protocol-version'] = '0'
        response.headers['expo-sfv-version'] = '0'
        response.headers['cache-control'] = 'private, max-age=0'
      end

      def build_manifest(release, platform)
        {
          id: release.id,
          createdAt: release.created_at.iso8601,
          runtimeVersion: release.runtime_version,
          launchAsset: manifest_launch_asset(release, platform),
          assets: [],
          metadata: {},
          extra: {}
        }
      end

      def manifest_launch_asset(release, platform)
        {
          hash: release.checksum,
          key: "bundle-#{platform}",
          contentType: 'application/javascript',
          url: release.download_url
        }
      end

      def render_missing_param(name)
        render json: { error: "#{name} is required" }, status: :bad_request
      end

      def render_service_errors(service)
        render json: { errors: service.errors }, status: :unprocessable_content
      end
    end
  end
end
