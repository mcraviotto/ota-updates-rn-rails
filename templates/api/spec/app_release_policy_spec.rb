require 'rails_helper'

RSpec.describe AppReleasePolicy, type: :policy do
  let(:release) { build(:app_release) }

  def policy_for(user)
    described_class.new(user, release)
  end

  # Adapt: change role traits to match your user factory
  describe '#index?' do
    it 'allows admin' do
      expect(policy_for(build(:user, :admin)).index?).to be true
    end

    it 'denies non-admin roles' do
      expect(policy_for(build(:user)).index?).to be false
    end
  end

  describe '#create?' do
    it 'allows admin' do
      expect(policy_for(build(:user, :admin)).create?).to be true
    end

    it 'denies non-admin roles' do
      expect(policy_for(build(:user)).create?).to be false
    end
  end

  describe '#update?' do
    it 'allows admin' do
      expect(policy_for(build(:user, :admin)).update?).to be true
    end

    it 'denies non-admin roles' do
      expect(policy_for(build(:user)).update?).to be false
    end
  end
end
