# frozen_string_literal: true

require_relative "test_helper"

class TestDependencyAnalyzer < Minitest::Test
  def test_calculates_version_distance_for_outdated_gem
    spec = LibyearRb::Spec.new(name: "rails", version: "6.0.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0"), created_at: Date.new(2023, 1, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.1.0"), created_at: Date.new(2022, 1, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.0.0"), created_at: Date.new(2021, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    assert_equal 2, result.version_distance
  end

  def test_calculates_libyear_in_days_for_outdated_gem
    spec = LibyearRb::Spec.new(name: "rails", version: "6.0.0", direct: true)
    current_date = Date.new(2021, 1, 1)
    latest_date = Date.new(2023, 1, 1)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0"), created_at: latest_date, prerelease?: false),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.0.0"), created_at: current_date, prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    assert_equal 730, result.libyear_in_days
  end

  def test_returns_result_with_zero_distance_when_gem_is_up_to_date
    spec = LibyearRb::Spec.new(name: "rails", version: "7.0.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0"), created_at: Date.new(2023, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    assert_equal 0, result.version_distance
    assert_equal 0, result.libyear_in_days
  end

  def test_returns_nil_when_current_version_not_in_metadata
    spec = LibyearRb::Spec.new(name: "rails", version: "5.0.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0"), created_at: Date.new(2023, 1, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.0.0"), created_at: Date.new(2021, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    assert_nil result
  end

  def test_handles_prerelease_current_version
    spec = LibyearRb::Spec.new(name: "rails", version: "7.0.0.rc1", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0"), created_at: Date.new(2023, 2, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0.rc1"), created_at: Date.new(2023, 1, 15), prerelease?: true),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.1.0"), created_at: Date.new(2022, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    refute_nil result
    assert_equal "7.0.0", result.latest_version.to_s
  end

  def test_skips_prerelease_versions_for_stable_current_version
    spec = LibyearRb::Spec.new(name: "rails", version: "6.0.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0.rc1"), created_at: Date.new(2023, 2, 1), prerelease?: true),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.1.0"), created_at: Date.new(2022, 1, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.0.0"), created_at: Date.new(2021, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    refute_nil result
    assert_equal "6.1.0", result.latest_version.to_s
  end

  def test_ignores_prereleases_when_counting_version_distance_for_stable_current_version
    spec = LibyearRb::Spec.new(name: "rails", version: "6.1.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0.rc1"), created_at: Date.new(2023, 2, 1), prerelease?: true),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.1.0"), created_at: Date.new(2022, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    assert_equal 0, result.version_distance
    assert_equal 0, result.libyear_in_days
    assert_equal "6.1.0", result.latest_version.to_s
  end

  def test_counts_platform_variants_of_the_same_version_once
    # Gems like grpc publish several platform-specific variants (ruby,
    # x86_64-linux, arm64-darwin, ...) of each release, which show up as
    # multiple entries with the same version number.
    spec = LibyearRb::Spec.new(name: "grpc", version: "1.60.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "grpc", number: Gem::Version.new("1.62.0"), created_at: Date.new(2024, 3, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "grpc", number: Gem::Version.new("1.62.0"), created_at: Date.new(2024, 3, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "grpc", number: Gem::Version.new("1.62.0"), created_at: Date.new(2024, 3, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "grpc", number: Gem::Version.new("1.61.0"), created_at: Date.new(2024, 2, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "grpc", number: Gem::Version.new("1.61.0"), created_at: Date.new(2024, 2, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "grpc", number: Gem::Version.new("1.61.0"), created_at: Date.new(2024, 2, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "grpc", number: Gem::Version.new("1.60.0"), created_at: Date.new(2024, 1, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "grpc", number: Gem::Version.new("1.60.0"), created_at: Date.new(2024, 1, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "grpc", number: Gem::Version.new("1.60.0"), created_at: Date.new(2024, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    assert_equal 2, result.version_distance
    assert_equal Gem::Version.new("1.62.0"), result.latest_version
    assert_equal 60, result.libyear_in_days
  end

  def test_ensures_libyear_is_never_negative
    spec = LibyearRb::Spec.new(name: "rails", version: "6.0.0", direct: true)
    # Edge case: latest version has earlier date than current
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.1.0"), created_at: Date.new(2020, 1, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.0.0"), created_at: Date.new(2021, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    assert_equal 0, result.libyear_in_days
  end

  def test_passes_through_metadata_fields
    spec = LibyearRb::Spec.new(name: "rails", version: "6.0.0", direct: true)
    current_date = Date.new(2021, 1, 1)
    latest_date = Date.new(2023, 1, 1)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0"), created_at: latest_date, prerelease?: false),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.0.0"), created_at: current_date, prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    assert_equal "rails", result.name
    assert_equal "6.0.0", result.current_version
    assert_equal current_date, result.current_version_release_date
    assert_equal Gem::Version.new("7.0.0"), result.latest_version
    assert_equal latest_date, result.latest_version_release_date
    assert_equal 1, result.version_distance
    assert_equal 730, result.libyear_in_days
  end

  def test_outdated_since_is_release_date_of_first_newer_version
    # The motivating case: 1.0.0 is ten years old, but 1.0.1 was only
    # released yesterday. Libyear is ~10 years; outdated is 1 day.
    spec = LibyearRb::Spec.new(name: "x", version: "1.0.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "x", number: Gem::Version.new("1.0.1"), created_at: Date.new(2026, 12, 19), prerelease?: false),
      LibyearRb::GemVersion.new(name: "x", number: Gem::Version.new("1.0.0"), created_at: Date.new(2016, 12, 19), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata, as_of: Date.new(2026, 12, 20))

    assert_equal 3652, result.libyear_in_days
    assert_equal Date.new(2026, 12, 19), result.outdated_since
    assert_equal 1, result.outdated_in_days
  end

  def test_outdated_since_uses_earliest_newer_release_when_backports_exist
    # 6.0.1 is a backport released after 6.1.0, so the first opportunity to
    # upgrade from 6.0.0 was the 6.1.0 release.
    spec = LibyearRb::Spec.new(name: "rails", version: "6.0.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.1.0"), created_at: Date.new(2022, 1, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.0.1"), created_at: Date.new(2022, 6, 1), prerelease?: false),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.0.0"), created_at: Date.new(2021, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata, as_of: Date.new(2023, 1, 1))

    assert_equal Date.new(2022, 1, 1), result.outdated_since
    assert_equal 365, result.outdated_in_days
  end

  def test_outdated_ignores_prereleases_for_stable_current_version
    spec = LibyearRb::Spec.new(name: "rails", version: "6.1.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0.rc1"), created_at: Date.new(2023, 2, 1), prerelease?: true),
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("6.1.0"), created_at: Date.new(2022, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata, as_of: Date.new(2023, 3, 1))

    assert_nil result.outdated_since
    assert_equal 0, result.outdated_in_days
  end

  def test_outdated_is_zero_when_up_to_date
    spec = LibyearRb::Spec.new(name: "rails", version: "7.0.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "rails", number: Gem::Version.new("7.0.0"), created_at: Date.new(2023, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    assert_nil result.outdated_since
    assert_equal 0, result.outdated_in_days
  end

  def test_outdated_defaults_to_measuring_against_today
    spec = LibyearRb::Spec.new(name: "x", version: "1.0", direct: true)
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "x", number: Gem::Version.new("2.0"), created_at: Date.today - 10, prerelease?: false),
      LibyearRb::GemVersion.new(name: "x", number: Gem::Version.new("1.0"), created_at: Date.new(2022, 1, 1), prerelease?: false)
    ]

    result = LibyearRb::DependencyAnalyzer.freshness(spec, versions_metadata)

    assert_equal 10, result.outdated_in_days
  end

  def test_is_direct_defaults_to_true
    versions_metadata = [
      LibyearRb::GemVersion.new(name: "x", number: Gem::Version.new("2.0"), created_at: Date.today, prerelease?: false),
      LibyearRb::GemVersion.new(name: "x", number: Gem::Version.new("1.0"), created_at: Date.new(2022, 1, 1), prerelease?: false)
    ]

    direct_spec = LibyearRb::Spec.new(name: "x", version: "1.0", direct: true)
    result = LibyearRb::DependencyAnalyzer.freshness(direct_spec, versions_metadata)

    assert result.is_direct

    indirect_spec = LibyearRb::Spec.new(name: "x", version: "1.0")
    result = LibyearRb::DependencyAnalyzer.freshness(indirect_spec, versions_metadata)

    refute result.is_direct
  end
end
