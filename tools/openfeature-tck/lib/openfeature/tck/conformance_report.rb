# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "rbconfig"

module OpenFeature
  module TCK
    # The conformance report of Appendix F: <name>.json says what was tested and whether it passed, and <name>.ndjson
    # holds the results as Cucumber Messages. The suite itself puts no path, address or environment value into it.
    class ConformanceReport
      VARIABLE = "TCK_REPORT_DIR"
      # Whatever else a control says is "custom": neither of the two ways the specification knows.
      BACKEND_TYPES = {"http" => "http", "in_process" => "in-process"}.freeze
      STATUSES = {passed: "PASSED", failed: "FAILED", skipped: "SKIPPED"}.freeze
      # Messages before version 27 did not name the run a message belongs to.
      NAMES_RUN = Cucumber::Messages::TestRunStarted.method_defined?(:id)
      private_constant :BACKEND_TYPES, :STATUSES, :NAMES_RUN

      # The report the environment asks for, if it does.
      def self.requested(suite)
        directory = ENV[VARIABLE].to_s.strip
        new(directory, suite) unless directory.empty?
      end

      attr_reader :path

      # A suite name is not a path: "flagd/rpc" stays in the directory.
      def initialize(directory, suite)
        file = File.join(File.expand_path(directory), suite.to_s.gsub(/[^A-Za-z0-9._-]/, "-"))
        @path = "#{file}.json"
        @results_path = "#{file}.ndjson"
      end

      # Removes what an earlier run left, so that a run that writes no report leaves none.
      def remove
        File.delete(*[@path, @results_path].select { |file| File.exist?(file) })
      end

      # Writes both files or none.
      def write(run)
        results = results(run)
        report = JSON.pretty_generate(envelope(run, results))
        FileUtils.mkdir_p(File.dirname(@path))
        File.binwrite(@results_path, results)
        # Last, as this is the file that says there is a report.
        File.binwrite(@path, "#{report}\n")
      rescue
        FileUtils.rm_f([@path, @results_path])
        raise
      end

      private

      def envelope(run, results)
        config = run.config
        {
          schemaVersion: "1",
          provider: {
            name: run.scenarios.filter_map(&:provider_name).first || config.name,
            language: "ruby",
            configuration: config.name
          },
          sdk: {name: "openfeature-sdk", version: OpenFeature::SDK::VERSION},
          tck: {implementation: "ruby-sdk-contrib/tools/openfeature-tck", version: VERSION, specRevision: Assets::REVISION},
          backend: {backendType: BACKEND_TYPES.fetch(config.control.backend_type.to_s, "custom")},
          declaration: {declared: config.claimed_tags.uniq.sort},
          conformance: run.verdict.passed? ? "passed" : "failed",
          results: {
            format: "cucumber-messages",
            formatVersion: Cucumber::Messages::VERSION,
            location: File.basename(@results_path),
            digest: "sha256:#{Digest::SHA256.hexdigest(results)}"
          },
          knownDeviations: deviations(run.verdict.standing_deviations)
        }.compact
      end

      # Nothing when there are none: an empty list would claim that there are no defects.
      def deviations(standing)
        return if standing.empty?

        standing.map do |deviation|
          {
            capability: CAPABILITIES[deviation.capability],
            scenario: deviation.scenario,
            issue: deviation.issue&.to_s,
            summary: deviation.summary
          }.compact
        end
      end

      def results(run) = messages(run).map { |message| "#{JSON.generate(message)}\n" }.join

      # The feature files, and for each scenario a test case with one step that holds its result: the reason of a
      # skip, or the step that failed.
      def messages(run)
        began = run.scenarios.filter_map(&:started).min || Time.now
        [
          {meta:},
          *run.scenarios.group_by(&:path).values.flat_map { |scenarios| scenarios.first.feature + scenarios.map(&:pickle) }
            .map { |envelope| envelope.to_h(camelize: true, reject_nil_values: true) },
          {testRunStarted: {timestamp: timestamp(began), **run_id(:id)}},
          *run.scenarios.map { |scenario| test_case(scenario.pickle.pickle.id) },
          *run.scenarios.flat_map { |scenario| result(scenario, began) },
          {testRunFinished: {success: run.verdict.passed?, timestamp: timestamp(Time.now), **run_id(:testRunStartedId)}}
        ]
      end

      def meta
        {
          protocolVersion: Cucumber::Messages::VERSION,
          implementation: {name: "openfeature-tck", version: VERSION},
          runtime: {name: RUBY_ENGINE, version: RUBY_ENGINE_VERSION},
          os: {name: RbConfig::CONFIG["host_os"]},
          cpu: {name: RbConfig::CONFIG["host_cpu"]}
        }
      end

      def test_case(id)
        {testCase: {id: "case-#{id}", pickleId: id, testSteps: [{id: "step-#{id}"}], **run_id(:testRunStartedId)}}
      end

      def result(scenario, began)
        id = scenario.pickle.pickle.id
        attempt = {testCaseStartedId: "attempt-#{id}"}
        started = scenario.started || began
        finished = timestamp(started + Rational(scenario.nanoseconds, 1_000_000_000))
        outcome = {
          duration: duration(scenario.nanoseconds),
          # What a provider raises may be bytes or broken, and JSON holds neither.
          message: scenario.reason&.dup&.force_encoding(Encoding::UTF_8)&.scrub,
          status: STATUSES.fetch(scenario.status)
        }.compact
        [
          {testCaseStarted: {id: "attempt-#{id}", testCaseId: "case-#{id}", attempt: 0, timestamp: timestamp(started)}},
          {testStepFinished: {**attempt, testStepId: "step-#{id}", testStepResult: outcome, timestamp: finished}},
          {testCaseFinished: {**attempt, timestamp: finished, willBeRetried: false}}
        ]
      end

      def run_id(field) = NAMES_RUN ? {field => "run"} : {}

      def timestamp(time) = {seconds: time.to_i, nanos: time.nsec}

      def duration(nanoseconds) = %i[seconds nanos].zip(nanoseconds.divmod(1_000_000_000)).to_h
    end
    private_constant :ConformanceReport
  end
end
