# frozen_string_literal: true

# Adapt:
#   - Change authorization checks to match your role system
#   - The check/manifest endpoints skip auth entirely (handled in controller),
#     so no policy methods are needed for those actions.

class AppReleasePolicy < ApplicationPolicy
  def index?
    user.admin?
  end

  def show?
    user.admin?
  end

  def create?
    user.admin?
  end

  def update?
    user.admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end
end
