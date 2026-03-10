require 'rails_helper'

RSpec.describe AppReleases::PublishService, type: :service do
  # Adapt: change to your admin user factory
  let(:admin) { create(:user, :admin) }
  let(:bundle_file) do
    Rack::Test::UploadedFile.new(
      StringIO.new('fake bundle content'),
      'application/gzip',
      true,
      original_filename: 'bundle.tar.gz'
    )
  end

  def publish(overrides = {})
    defaults = {
      platform: 'ios',
      runtime_version: '1.0.0',
      bundle: bundle_file
    }
    described_class.call(user: admin, params: defaults.merge(overrides))
  end

  describe '.call' do
    context 'with valid params' do
      it 'creates an app release' do
        service = publish

        expect(service).to be_success
        release = service.result
        expect(release).to be_persisted
        expect(release.platform).to eq('ios')
        expect(release.runtime_version).to eq('1.0.0')
        expect(release.bundle_version).to eq(1)
        expect(release.checksum).to be_present
        expect(release.published_by).to eq(admin)
        expect(release.bundle).to be_attached
      end

      it 'auto-increments bundle_version' do
        create(:app_release, published_by: admin, platform: :ios,
                             runtime_version: '1.0.0', bundle_version: 3)

        service = publish
        expect(service.result.bundle_version).to eq(4)
      end

      it 'computes SHA256 checksum of the bundle' do
        service = publish

        expected = Digest::SHA256.hexdigest('fake bundle content')
        expect(service.result.checksum).to eq(expected)
      end
    end

    context 'with invalid params' do
      it 'fails when platform is blank' do
        service = publish(platform: '')
        expect(service).to be_failure
      end

      it 'fails when runtime_version is blank' do
        service = publish(runtime_version: '')
        expect(service).to be_failure
      end

      it 'fails when bundle is blank' do
        service = publish(bundle: nil)
        expect(service).to be_failure
      end

      it 'fails when platform is invalid' do
        service = publish(platform: 'windows')
        expect(service).to be_failure
      end
    end
  end
end
