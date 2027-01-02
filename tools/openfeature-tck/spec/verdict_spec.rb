# frozen_string_literal: true

require "spec_helper"

module OpenFeature
  module TCK
    RSpec.describe "The verdict" do
      def lines(run) = run.verdict.to_s.lines(chomp: true)

      it "says what was tested, by which control, and what was not asked" do
        run = run_suite(capabilities: Helpers::IN_MEMORY_CAPABILITIES)

        expect(run.verdict).to be_passed
        expect(lines(run).first(6)).to eq([
          "tck [test]: conformance PASSED, own tests none",
          "  55 passed, 0 failed, 10 skipped, 0 did not run",
          "  backend control: in_process",
          "  claimed: @events, @configuration-change, @object, @variants, @disabled-flags, @targeting, " \
            "@standard-reasons, @string-typing, @fully-typed-values, @large-integers",
          "  not claimed: @lifecycle (a MUST behind it: requirements 2.8.2 and 2.8.3, for a provider that defines init), " \
            "@reinitialization, @stale, @unavailable (a MUST behind it: requirement 2.8.3, for a provider that defines init), " \
            "@numeric-coercion",
          "  not expressible in Ruby: nothing"
        ])
        # RSpec lists each skipped scenario with its reason; the verdict only counts them.
        expect(lines(run).size).to eq(6)
      end

      it "marks an unclaimed @object, and says when nothing is claimed" do
        run = run_suite

        expect(lines(run)).to include("  claimed: nothing", a_string_including("@object (a MUST behind it: conditional requirement 2.2.2.1)"))
      end

      it "lists each failure with its step, on one line" do
        control = InMemoryControl.new
        run = run_suite(control:, new_provider: -> { raise "no\nprovider" })

        expect(run.verdict.result).to eq("FAILED")
        expect(lines(run)).to include(a_string_matching(/\A  failed: gherkin\/metadata.feature:\d+ .*: step "a stable provider": no provider\z/))
      end

      it "fails a partial run and names what did not run" do
        run = run_suite(only: /identifies itself/)

        expect(run.verdict.result).to eq("FAILED")
        expect(lines(run)[1]).to match(/1 passed, 0 failed, \d+ skipped, [1-9]\d* did not run/)
        expect(lines(run)).to include(a_string_starting_with("  did not run: gherkin/errors.feature:"))
      end

      it "gives no result when no scenario ran" do
        run = run_suite(only: /\A\z/)

        expect(run.verdict.to_s)
          .to eq("tck [test]: conformance NO RESULT: no scenario was run; a filter that leaves nothing to run is not a pass")
        expect(run.verdict).not_to be_passed
      end

      it "fails when something failed around the scenarios" do
        run = run_suite
        run.failed_outside_scenarios("removing the backend failed: busy")

        expect(run.verdict.result).to eq("FAILED")
        expect(lines(run).last).to eq("  removing the backend failed: busy")
      end

      describe "with known deviations" do
        let(:explained) { KnownDeviation.new(summary: "narrows 0.5 to 0", capability: :numeric_coercion, issue: "https://example.org/1") }
        let(:outdated) { KnownDeviation.new(summary: "loses the value", scenario: "Resolve values") }

        it "shows them, without changing the result" do
          control = InMemoryControl.new
          run = run_suite(known_deviations: [explained])

          expect(run.verdict).to be_passed
          expect(lines(run)).to include("  known deviation, @numeric-coercion: narrows 0.5 to 0 (https://example.org/1)")

          run = run_suite(control:, new_provider: -> {}, known_deviations: [outdated])
          expect(run.verdict.result).to eq("FAILED")
          expect(lines(run)).to include('  known deviation, "Resolve values": loses the value (not tracked)')
        end

        it "warns about one whose scenario passed, and still passes" do
          run = run_suite(known_deviations: [outdated])

          expect(run.verdict).to be_passed
          expect(lines(run)).to include('  WARNING: remove the known deviation for "Resolve values" (loses the value): the scenario passed')
        end
      end
    end
  end
end
