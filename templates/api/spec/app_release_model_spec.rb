require 'rails_helper'

RSpec.describe AppRelease, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:published_by).class_name('User') }
    it { is_expected.to have_one_attached(:bundle) }
  end

  describe 'validations' do
    subject(:release) { build(:app_release) }

    it { is_expected.to validate_presence_of(:platform) }
    it { is_expected.to validate_presence_of(:runtime_version) }
    it { is_expected.to validate_presence_of(:bundle_version) }
    it { is_expected.to validate_presence_of(:checksum) }

    it {
      expect(release).to validate_uniqueness_of(:bundle_version)
        .scoped_to(%i[platform runtime_version])
    }

    it {
      expect(release).to validate_numericality_of(:bundle_version)
        .only_integer
        .is_greater_than(0)
    }
  end

  describe 'enum' do
    subject(:release) { build(:app_release) }

    it {
      expect(release).to define_enum_for(:platform)
        .backed_by_column_of_type(:string)
        .with_values(ios: 'ios', android: 'android')
    }
  end

  describe 'scopes' do
    # Adapt: create an admin user using your factory
    let(:admin) { create(:user, :admin) }

    describe '.active' do
      it 'returns only active releases' do
        active = create(:app_release, published_by: admin,
                                      is_active: true, bundle_version: 1)
        create(:app_release, :inactive, published_by: admin, bundle_version: 2)

        expect(described_class.active).to eq([active])
      end
    end

    describe '.for_platform' do
      it 'filters by platform' do
        ios = create(:app_release, published_by: admin,
                                   platform: :ios, bundle_version: 1)
        create(:app_release, :android, published_by: admin, bundle_version: 2)

        expect(described_class.for_platform(:ios)).to eq([ios])
      end
    end

    describe '.for_runtime' do
      it 'filters by runtime version' do
        v1 = create(:app_release, published_by: admin,
                                  runtime_version: '1.0.0', bundle_version: 1)
        create(:app_release, published_by: admin,
                             runtime_version: '2.0.0', bundle_version: 2)

        expect(described_class.for_runtime('1.0.0')).to eq([v1])
      end
    end
  end

  describe '.latest_for' do
    let(:admin) { create(:user, :admin) }

    it 'returns the latest active release' do
      create(:app_release, published_by: admin, platform: :ios,
                           runtime_version: '1.0.0', bundle_version: 1)
      latest = create(:app_release, published_by: admin, platform: :ios,
                                    runtime_version: '1.0.0', bundle_version: 2)
      create(:app_release, :inactive, published_by: admin, platform: :ios,
                                      runtime_version: '1.0.0', bundle_version: 3)

      expect(described_class.latest_for('ios', '1.0.0')).to eq(latest)
    end

    it 'returns nil when no active release exists' do
      expect(described_class.latest_for('ios', '1.0.0')).to be_nil
    end
  end

  describe '.next_bundle_version' do
    let(:admin) { create(:user, :admin) }

    it 'returns 1 when no releases exist' do
      expect(described_class.next_bundle_version('ios', '1.0.0')).to eq(1)
    end

    it 'increments from the highest existing version' do
      create(:app_release, published_by: admin, platform: :ios,
                           runtime_version: '1.0.0', bundle_version: 5)

      expect(described_class.next_bundle_version('ios', '1.0.0')).to eq(6)
    end
  end

  describe '#download_url' do
    before do
      ActiveStorage::Current.url_options = { host: 'http://localhost:3000' }
    end

    it 'returns a URL when bundle is attached' do
      release = build(:app_release)
      expect(release.download_url).to be_present
    end

    it 'returns nil when bundle is not attached' do
      release = build(:app_release)
      release.bundle.detach
      expect(release.download_url).to be_nil
    end
  end
end

# Factory — add to spec/factories/app_releases.rb:
#
# FactoryBot.define do
#   factory :app_release do
#     association :published_by, factory: %i[user admin]
#     platform { :ios }
#     runtime_version { '1.0.0' }
#     sequence(:bundle_version) { |n| n }
#     release_notes { 'Bug fixes and improvements' }
#     is_mandatory { true }
#     is_active { true }
#     checksum { SecureRandom.hex(32) }
#     metadata { { filename: 'bundle.tar.gz', byte_size: 1024, content_type: 'application/gzip' } }
#
#     after(:build) do |release|
#       release.bundle.attach(
#         io: StringIO.new('fake bundle content'),
#         filename: 'bundle.tar.gz',
#         content_type: 'application/gzip'
#       )
#     end
#
#     trait :android do
#       platform { :android }
#     end
#
#     trait :inactive do
#       is_active { false }
#     end
#
#     trait :optional do
#       is_mandatory { false }
#     end
#   end
# end
