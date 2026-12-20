# frozen_string_literal: true

module LibyearRb
  class PlaintextFormatter < Formatter
    UNKNOWN = "Unknown"
    COLUMN_BUFFER = 3
    HEADERS = ["Gem", "Version", "Date", "Version", "Date", "Libyears", "Since", "Years"].freeze
    # Headers spanning several columns, printed on a row above HEADERS.
    GROUP_HEADERS = {"Current" => 1..2, "Latest" => 3..4, "Outdated" => 6..7}.freeze
    GROUP_FILL = "-"

    def generate(results)
      total_days = results.sum { |r| r.libyear_in_days || 0 }
      total_versions = results.sum { |r| r.version_distance || 0 }
      total_outdated_days = results.sum { |r| r.outdated_in_days || 0 }

      visible_results = @indirect ? results : results.select(&:is_direct)
      visible_results = visible_results.reject do |result|
        result.version_distance.zero?
      end

      return if visible_results.empty?

      rows = visible_results.map { |result| row_for(result) }

      widths = calculate_widths(rows)
      @io.puts group_header_row(widths)
      @io.puts format_row(HEADERS, widths)
      @io.puts divider(widths)
      rows.each { |row| @io.puts format_row(row, widths) }

      @io.puts "System is %.2f libyears behind" % (total_days / 365.0)
      @io.puts "Total releases behind: #{total_versions}"
      @io.puts "Total time outdated: %.2f years" % (total_outdated_days / 365.0)
    end

    private

    def row_for(result)
      [
        result.name.to_s,
        result.current_version&.to_s || UNKNOWN,
        result.current_version_release_date&.strftime("%Y-%m-%d") || UNKNOWN,
        result.latest_version&.to_s || UNKNOWN,
        result.latest_version_release_date&.strftime("%Y-%m-%d") || UNKNOWN,
        result.libyear_in_days ? "%.2f" % (result.libyear_in_days / 365.0) : UNKNOWN,
        result.outdated_since&.strftime("%Y-%m-%d") || UNKNOWN,
        result.outdated_in_days ? "%.2f" % (result.outdated_in_days / 365.0) : UNKNOWN
      ]
    end

    def calculate_widths(rows)
      [HEADERS, *rows].transpose.map { |column| column.map(&:length).max + COLUMN_BUFFER }
    end

    def format_row(values, widths)
      values.zip(widths).map { |value, width| value.rjust(width) }.join(" ")
    end

    # Draws each group header as a line like "--- Current ---" across the
    # columns it spans, ignoring the leading buffer of the first column.
    def group_header_row(widths)
      line = +""
      GROUP_HEADERS.each do |title, range|
        start = widths[0...range.begin].sum + range.begin
        line << " " * (start - line.length + COLUMN_BUFFER)
        span = widths[range].sum + range.size - 1
        line << " #{title} ".center(span - COLUMN_BUFFER, GROUP_FILL)
      end
      line
    end

    def divider(widths)
      widths.map { |w| "." * w }.join(" ")
    end
  end
end
