require 'rails_helper'

# Adapt:
#   - Change user factory traits to match your roles
#   - Change `auth_headers` helper to match your auth setup
#   - Update endpoint paths if your API is versioned differently

RSpec.describe 'AppReleases API', type: :request do
  let(:admin) { create(:user, :admin) }

  describe 'GET /api/v1/app_releases/manifest' do
    let(:expo_headers) do
      {
        'expo-platform' => 'ios',
        'expo-runtime-version' => '1.0.0'
      }
    end

    it 'returns no_content when no update exists' do
      get '/api/v1/app_releases/manifest', headers: expo_headers

      expect(response).to have_http_status(:no_content)
      expect(response.headers['expo-protocol-version']).to eq('0')
    end

    it 'returns expo manifest when update is available' do
      release = create(:app_release, published_by: admin, platform: :ios,
                                     runtime_version: '1.0.0', bundle_version: 1)

      get '/api/v1/app_releases/manifest', headers: expo_headers

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      expect(json['id']).to eq(release.id)
      expect(json['runtimeVersion']).to eq('1.0.0')
      expect(json['launchAsset']['hash']).to eq(release.checksum)
      expect(json['launchAsset']['url']).to be_present
    end

    it 'does not require authentication' do
      get '/api/v1/app_releases/manifest', headers: expo_headers
      expect(response).not_to have_http_status(:unauthorized)
    end
  end

  describe 'GET /api/v1/app_releases/check' do
    it 'returns no_content when no update exists' do
      get '/api/v1/app_releases/check',
          params: { platform: 'ios', runtime_version: '1.0.0' }
      expect(response).to have_http_status(:no_content)
    end

    it 'returns the latest release' do
      create(:app_release, published_by: admin, platform: :ios,
                           runtime_version: '1.0.0', bundle_version: 1)

      get '/api/v1/app_releases/check',
          params: { platform: 'ios', runtime_version: '1.0.0' }

      expect(response).to have_http_status(:ok)
      json = response.parsed_body
      expect(json['update']['bundle_version']).to eq(1)
    end
  end

  describe 'POST /api/v1/app_releases' do
    let(:bundle_file) do
      Rack::Test::UploadedFile.new(
        StringIO.new('fake bundle content'),
        'application/gzip',
        true,
        original_filename: 'bundle.tar.gz'
      )
    end

    it 'requires admin authentication' do
      post '/api/v1/app_releases'
      expect(response).to have_http_status(:unauthorized)
    end

    it 'creates a new release' do
      post '/api/v1/app_releases',
           headers: auth_headers(admin),
           params: {
             platform: 'ios',
             runtime_version: '1.0.0',
             bundle: bundle_file,
             release_notes: 'Initial release'
           }

      expect(response).to have_http_status(:created)
      json = response.parsed_body
      expect(json['app_release']['bundle_version']).to eq(1)
    end
  end

  describe 'PATCH /api/v1/app_releases/:id' do
    let!(:release) do
      create(:app_release, published_by: admin,
                           is_active: true, bundle_version: 1)
    end

    it 'toggles is_active' do
      patch "/api/v1/app_releases/#{release.id}",
            headers: auth_headers(admin),
            params: { app_release: { is_active: false } }

      expect(response).to have_http_status(:ok)
      expect(release.reload.is_active).to be false
    end
  end
end
