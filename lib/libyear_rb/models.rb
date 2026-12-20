# frozen_string_literal: true

module LibyearRb
  Lockfile = Data.define(:sources, :platforms, :dependencies, :ruby_version, :bundled_with)
  Source = Data.define(:type, :remote, :revision, :specs, :options)
  Spec = Data.define(:name, :version, :dependencies, :direct) do
    def initialize(name:, version:, dependencies: [], direct: false)
      super
    end
  end
  Dependency = Data.define(:name, :version_requirements)
  Platform = Data.define(:name)
  RubyVersion = Data.define(:version, :engine, :patchlevel)
  GemVersion = Data.define(:name, :number, :created_at, :prerelease?)

  Result = Data.define(
    :name,
    :current_version,
    :current_version_release_date,
    :latest_version,
    :latest_version_release_date,
    :version_distance,
    :is_direct,
    :libyear_in_days,
    :outdated_since,
    :outdated_in_days
  ) do
    def initialize(outdated_since: nil, outdated_in_days: nil, **)
      super
    end
  end
end
