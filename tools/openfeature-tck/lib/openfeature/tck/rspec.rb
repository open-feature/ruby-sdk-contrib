# frozen_string_literal: true

require "rspec/core"

module OpenFeature
  module TCK
    # Declares the conformance suite of one configuration of a provider: one RSpec example per scenario, and a
    # verdict after the run. Call it at the top level of a spec file.
    #
    # name:: of the configuration, such as "flagd-rpc"
    # control:: changes the backend; it says how with backend_type
    # new_provider:: returns a new provider, once per scenario, when the backend is up
    # new_unavailable_provider:: returns a provider that cannot reach its backend, for :unavailable
    # capabilities:: what the provider claims; nothing by default
    # known_deviations:: KnownDeviation entries that explain an unclaimed capability or a failing basic scenario
    # event_timeout:: seconds to wait for an event, unless the scenario says how long
    # ready_timeout:: seconds the provider may take to get ready, and any other single call
    # startup_timeout:: seconds the backend may take to start, pulling its images not included
    def self.describe(name, control:, new_provider:, new_unavailable_provider: nil, capabilities: [],
      known_deviations: [], event_timeout: 12, ready_timeout: 30, startup_timeout: 60)
      # Before anything that can refuse the run.
      report = ConformanceReport.requested(name)
      report&.remove
      raise Error, "a dry run gives no result" if ::RSpec.configuration.dry_run?

      config = Config.new(name:, control:, new_provider:, new_unavailable_provider:, capabilities: Array(capabilities),
        known_deviations: Array(known_deviations), event_timeout:, ready_timeout:, startup_timeout:)
      Suite.declare(Run.new(config), caller, report)
      nil
    rescue => e
      # Whatever RSpec is told to exit with, a suite that was refused does not pass.
      Suite.refuse(name)
      raise unless e.is_a?(Error)

      raise Error, "tck [#{name}]: conformance NO RESULT: #{e.message}"
    end

    # A run as an RSpec example group.
    class Suite
      # A suite that describe refused. It never passes, and so the process does not either.
      Refused = Data.define(:name, :pid) do
        def passed? = false

        def report(_reporter) = ResultFile.append("NO RESULT", name)
      end

      @all = []

      class << self
        def declare(run, location, conformance_report)
          if conformance_report && @all.grep(self).any? { |suite| suite.report_path == conformance_report.path }
            raise Error, "another suite writes the same report, so give this one a name of its own"
          end

          @all << new(run, location, conformance_report)
        end

        def refuse(name)
          @all << Refused.new(name:, pid: Process.pid)
        end

        def report_all
          reporter = ::RSpec.configuration.reporter
          @all.each { |suite| suite.report(reporter) }
          failed = @all.reject(&:passed?)
          raise Error, "conformance did not pass: #{failed.map(&:name).join(", ")}" if failed.any?
        end

        # The last word on the exit status: a suite that did not pass fails the process, whatever a setting or a
        # stray exit says.
        def guard
          # Under rspec/autorun the specs run in an at_exit handler that is still to come.
          return if ::RSpec::Core::Runner.installed_at_exit? && !::RSpec::Core::Runner.autorun_disabled?

          failed = @all.select { |suite| suite.pid == Process.pid && !suite.passed? }
          return if failed.empty? || !($!.nil? || ($!.is_a?(SystemExit) && $!.success?))

          warn "tck: conformance did not pass (#{failed.map(&:name).join(", ")}), so the exit code is 1"
          exit 1
        end
      end

      attr_reader :pid

      def initialize(run, location, conformance_report)
        @run = run
        @conformance_report = conformance_report
        @pid = Process.pid
        @passed = false
        @examples = define_group(location)
      end

      def name = @run.config.name

      def passed? = @passed

      def report_path = @conformance_report&.path

      def report(reporter)
        take_over_from_rspec
        written = write_conformance_report
        verdict = @run.verdict
        reporter.message("\ntck [#{name}]: report written to #{report_path}") if written
        reporter.message("\n#{verdict}")
        ResultFile.append(verdict.result, name)
        @passed = verdict.passed?
      end

      private

      # The location is the caller of describe, so that RSpec names the adopter's file and not this one.
      def define_group(location)
        run = @run
        examples = {}
        ::RSpec.describe("OpenFeature provider conformance: #{name}", order: :defined, caller: location) do
          before(:context) { run.start }
          after(:context) { run.stop }
          run.scenarios.each do |scenario|
            examples[scenario] = it(scenario.id, skip: scenario.reason, caller: location) do
              skip "no result: #{run.no_result}" if run.no_result
              run.run(scenario)
            end
          end
        end
        examples
      end

      # Whether there is one now. If it was asked for and cannot be written, the run fails.
      def write_conformance_report
        return false unless @conformance_report && @run.verdict.reportable?

        @conformance_report.write(@run)
        true
      rescue => e
        @run.failed_outside_scenarios("writing the report failed: #{e.message}")
        false
      end

      # RSpec knows what the scenarios cannot: a hook that failed, and a failure that was expected.
      def take_over_from_rspec
        @examples.each do |scenario, example|
          next if scenario.status == :skipped

          case example.execution_result.status
          when :failed
            scenario.fail("failed outside its steps: #{example.exception&.message}") unless scenario.status == :failed
          when :pending
            scenario.fail("it was marked pending, and an expected failure is a failure") if scenario.status == :passed
          end
        end
        return unless ::RSpec.world.non_example_failure

        @run.failed_outside_scenarios("a hook or the runner failed outside a scenario")
      end
    end
    private_constant :Suite

    at_exit { Suite.guard }

    ::RSpec.configure do |config|
      # Again, for rspec/autorun: a handler registered now runs after the one that runs the specs.
      config.prepend_before(:suite) do
        at_exit { Suite.guard }
        # Registered once the spec files are loaded, so that the verdict comes after their own after(:suite) hooks.
        ::RSpec.configuration.append_after(:suite) { Suite.report_all }
      end
    end
  end
end
