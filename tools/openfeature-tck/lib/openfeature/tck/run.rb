# frozen_string_literal: true

module OpenFeature
  module TCK
    # One suite: its scenarios and what became of each. The test runner calls #run once for each of them.
    class Run
      attr_reader :config, :scenarios

      # Why there is no result, if the run could not take place.
      attr_writer :no_result

      def initialize(config, files = Assets.files)
        @config = config
        @scenarios = Scenario.compile(files)
        Preflight.check(config, @scenarios)
        skip_unclaimed
        @failures = []
        @no_result = nil
      end

      # Something that failed around the scenarios, such as a hook. It fails the run.
      def failed_outside_scenarios(message)
        @failures << message
      end

      def verdict = Verdict.new(config, scenarios, no_result: @no_result, failures: @failures)

      # Raises if the scenario failed. It counts as failed from its start until it has passed, and one that failed
      # in any attempt stays failed, whatever a retry says.
      def run(scenario)
        first = scenario.status == :did_not_run
        scenario.fail("it started and did not finish") if first
        errors = attempt(scenario)
        if errors.any?
          scenario.fail(errors.join("; "))
        elsif first
          scenario.pass
        end
        raise Error, scenario.reason if scenario.status == :failed
      end

      private

      def skip_unclaimed
        claimed = config.claimed_tags
        scenarios.each do |scenario|
          missing = scenario.tags - claimed
          scenario.skip("not claimed: #{missing.join(" ")}") if missing.any?
        end
      end

      def attempt(scenario)
        steps = ScenarioRun.new(config, scenario)
        [-> { steps.call }, -> { steps.shutdown }].filter_map do |part|
          part.call
          nil
        rescue StandardError, ScriptError => e
          e.message
        end
      end
    end
    private_constant :Run
  end
end
