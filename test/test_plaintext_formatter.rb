# frozen_string_literal: true

require_relative "test_helper"
require "libyear_rb/formatters/plaintext_formatter"
require "stringio"

class TestPlaintextFormatter < Minitest::Test
  def test_formats_single_outdated_gem
    output = StringIO.new
    formatter = LibyearRb::PlaintextFormatter.new(io: output)
    results = [
      LibyearRb::Result.new(
        name: "rails",
        current_version: "6.0.0",
        current_version_release_date: Date.new(2019, 8, 16),
        latest_version: "7.1.0",
        latest_version_release_date: Date.new(2023, 10, 5),
        version_distance: 12,
        libyear_in_days: 1511,
        outdated_since: Date.new(2019, 9, 1),
        outdated_in_days: 1690,
        is_direct: true
      )
    ]

    formatter.generate(results)

    expected = <<~OUTPUT
                  ------ Current ------    ------ Latest -------                ---- Outdated -----
           Gem    Version          Date    Version          Date    Libyears         Since    Years
      ........ .......... ............. .......... ............. ........... ............. ........
         rails      6.0.0    2019-08-16      7.1.0    2023-10-05        4.14    2019-09-01     4.63
      System is 4.14 libyears behind
      Total releases behind: 12
      Total time outdated: 4.63 years
    OUTPUT
    assert_equal expected, output.string
  end

  def test_renders_results_in_input_order
    output = StringIO.new
    formatter = LibyearRb::PlaintextFormatter.new(io: output)
    results = [
      LibyearRb::Result.new(
        name: "zeitwerk",
        current_version: "2.5.0",
        current_version_release_date: Date.new(2020, 1, 1),
        latest_version: "2.6.0",
        latest_version_release_date: Date.new(2021, 1, 1),
        version_distance: 3,
        libyear_in_days: 180,
        outdated_since: Date.new(2020, 6, 1),
        outdated_in_days: 200,
        is_direct: true
      ),
      LibyearRb::Result.new(
        name: "activerecord",
        current_version: "6.0.0",
        current_version_release_date: Date.new(2020, 1, 1),
        latest_version: "7.0.0",
        latest_version_release_date: Date.new(2021, 1, 1),
        version_distance: 8,
        libyear_in_days: 730,
        outdated_since: Date.new(2020, 3, 1),
        outdated_in_days: 500,
        is_direct: true
      )
    ]

    formatter.generate(results)

    expected = <<~OUTPUT
                         ------ Current ------    ------ Latest -------                ---- Outdated -----
                  Gem    Version          Date    Version          Date    Libyears         Since    Years
      ............... .......... ............. .......... ............. ........... ............. ........
             zeitwerk      2.5.0    2020-01-01      2.6.0    2021-01-01        0.49    2020-06-01     0.55
         activerecord      6.0.0    2020-01-01      7.0.0    2021-01-01        2.00    2020-03-01     1.37
      System is 2.49 libyears behind
      Total releases behind: 11
      Total time outdated: 1.92 years
    OUTPUT
    assert_equal expected, output.string
  end

  def test_excludes_up_to_date_gems
    output = StringIO.new
    formatter = LibyearRb::PlaintextFormatter.new(io: output)
    results = [
      LibyearRb::Result.new(
        name: "outdated",
        current_version: "1.0.0",
        current_version_release_date: Date.new(2020, 1, 1),
        latest_version: "2.0.0",
        latest_version_release_date: Date.new(2021, 1, 1),
        version_distance: 5,
        libyear_in_days: 365,
        outdated_since: Date.new(2020, 2, 1),
        outdated_in_days: 300,
        is_direct: true
      ),
      LibyearRb::Result.new(
        name: "current",
        current_version: "1.0.0",
        current_version_release_date: Date.new(2020, 1, 1),
        latest_version: "1.0.0",
        latest_version_release_date: Date.new(2020, 1, 1),
        version_distance: 0,
        libyear_in_days: 0,
        outdated_since: nil,
        outdated_in_days: 0,
        is_direct: true
      )
    ]

    formatter.generate(results)

    assert_includes output.string, "outdated"
    refute_includes output.string, "current"
  end

  def test_hides_indirect_dependencies_when_indirect_is_false
    output = StringIO.new
    formatter = LibyearRb::PlaintextFormatter.new(io: output, indirect: false)
    results = [
      LibyearRb::Result.new(
        name: "direct-gem",
        current_version: "1.0.0",
        current_version_release_date: Date.new(2020, 1, 1),
        latest_version: "2.0.0",
        latest_version_release_date: Date.new(2021, 1, 1),
        version_distance: 3,
        libyear_in_days: 200,
        outdated_since: Date.new(2020, 2, 1),
        outdated_in_days: 250,
        is_direct: true
      ),
      LibyearRb::Result.new(
        name: "indirect-gem",
        current_version: "1.0.0",
        current_version_release_date: Date.new(2020, 1, 1),
        latest_version: "2.0.0",
        latest_version_release_date: Date.new(2021, 1, 1),
        version_distance: 5,
        libyear_in_days: 500,
        outdated_since: Date.new(2020, 3, 1),
        outdated_in_days: 400,
        is_direct: false
      )
    ]

    formatter.generate(results)

    expected = <<~OUTPUT
                       ------ Current ------    ------ Latest -------                ---- Outdated -----
                Gem    Version          Date    Version          Date    Libyears         Since    Years
      ............. .......... ............. .......... ............. ........... ............. ........
         direct-gem      1.0.0    2020-01-01      2.0.0    2021-01-01        0.55    2020-02-01     0.68
      System is 1.92 libyears behind
      Total releases behind: 8
      Total time outdated: 1.78 years
    OUTPUT
    assert_equal expected, output.string
  end

  def test_outputs_nothing_when_empty
    output = StringIO.new
    formatter = LibyearRb::PlaintextFormatter.new(io: output)

    formatter.generate([])

    assert_equal "", output.string
  end

  def test_displays_unknown_for_nil_values
    output = StringIO.new
    formatter = LibyearRb::PlaintextFormatter.new(io: output)
    results = [
      LibyearRb::Result.new(
        name: "mystery-gem",
        current_version: "1.0.0",
        current_version_release_date: Date.new(2020, 1, 1),
        latest_version: nil,
        latest_version_release_date: nil,
        version_distance: 5,
        libyear_in_days: nil,
        is_direct: true
      )
    ]

    formatter.generate(results)

    expected = <<~OUTPUT
                        ------ Current ------    ----- Latest -----                ---- Outdated ----
                 Gem    Version          Date    Version       Date    Libyears      Since      Years
      .............. .......... ............. .......... .......... ........... .......... ..........
         mystery-gem      1.0.0    2020-01-01    Unknown    Unknown     Unknown    Unknown    Unknown
      System is 0.00 libyears behind
      Total releases behind: 5
      Total time outdated: 0.00 years
    OUTPUT
    assert_equal expected, output.string
  end
end
