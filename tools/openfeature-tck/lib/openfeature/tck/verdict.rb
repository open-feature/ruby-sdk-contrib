# frozen_string_literal: true

module OpenFeature
  module TCK
    # What a run came to, by "When a run passes" in Appendix F, and the text that says so.
    class Verdict
      # The MUST requirements that are tested only behind a capability.
      MUST_BEHIND = {
        lifecycle: "requirements 2.8.2 and 2.8.3, for a provider that defines init",
        unavailable: "requirement 2.8.3, for a provider that defines init",
        object: "conditional requirement 2.2.2.1"
      }.freeze
      private_constant :MUST_BEHIND

      # "PASSED", "FAILED" or "NO RESULT"
      attr_reader :result

      def initialize(config, scenarios, no_result: nil, failures: [])
        @config = config
        @scenarios = scenarios
        @failures = failures
        @no_result = no_result || nothing_ran
        @result = if @no_result
          "NO RESULT"
        elsif failures.empty? && scenarios.all? { |scenario| %i[passed skipped].include?(scenario.status) }
          "PASSED"
        else
          "FAILED"
        end
      end

      def passed? = result == "PASSED"

      # Whether the scenarios say it all: each one passed, failed or was not claimed, and nothing failed around them.
      # Only then a report can stand for the run.
      def reportable? = @no_result.nil? && @failures.empty? && with(:did_not_run).empty?

      # The known deviations without the outdated ones.
      def standing_deviations = @config.known_deviations.reject { |deviation| outdated?(deviation) }

      def to_s
        head = "tck [#{@config.name}]: conformance"
        return "#{head} NO RESULT: #{one_line(@no_result)}" if @no_result

        [
          "#{head} #{result}, own tests none",
          "  #{counts}",
          "  backend control: #{@config.control.backend_type}",
          *capability_lines,
          *deviation_lines,
          *scenario_lines,
          *@failures.map { |failure| "  #{one_line(failure)}" }
        ].join("\n")
      end

      private

      def nothing_ran
        runnable = @scenarios.reject { |scenario| scenario.status == :skipped }
        return unless runnable.all? { |scenario| scenario.status == :did_not_run }

        why = @failures.empty? ? "a filter that leaves nothing to run is not a pass" : @failures.join("; ")
        "no scenario was run; #{why}"
      end

      def with(status) = @scenarios.select { |scenario| scenario.status == status }

      def counts
        %i[passed failed skipped did_not_run].map { |status| "#{with(status).size} #{status.to_s.tr("_", " ")}" }.join(", ")
      end

      def capability_lines
        claimed, unclaimed = CAPABILITIES.keys.partition { |capability| @config.claims?(capability) }
        marked = unclaimed.map do |capability|
          must = MUST_BEHIND[capability]
          "#{CAPABILITIES[capability]}#{" (a MUST behind it: #{must})" if must}"
        end
        [
          "  claimed: #{list(CAPABILITIES.values_at(*claimed))}",
          "  not claimed: #{list(marked)}",
          "  not expressible in Ruby: nothing"
        ]
      end

      def list(entries) = entries.empty? ? "nothing" : entries.join(", ")

      def deviation_lines
        outdated = @config.known_deviations - standing_deviations
        standing_deviations.map { |d| "  known deviation, #{subject(d)}: #{d.summary} (#{d.issue || "not tracked"})" } +
          outdated.map { |d| "  WARNING: remove the known deviation for #{subject(d)} (#{d.summary}): the scenario passed" }
      end

      def outdated?(deviation)
        deviation.scenario &&
          @scenarios.select { |scenario| scenario.name == deviation.scenario }.all? { |scenario| scenario.status == :passed }
      end

      def subject(deviation)
        deviation.capability ? CAPABILITIES.fetch(deviation.capability) : deviation.scenario.inspect
      end

      def scenario_lines
        with(:failed).map { |scenario| "  failed: #{scenario.id}: #{one_line(scenario.reason)}" } +
          with(:did_not_run).map { |scenario| "  did not run: #{scenario.id}" }
      end

      def one_line(text) = text.to_s.strip.gsub(/\s*\n\s*/, " ")
    end
    private_constant :Verdict
  end
end
