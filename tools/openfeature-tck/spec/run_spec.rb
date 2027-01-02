# frozen_string_literal: true

require "spec_helper"

module OpenFeature
  module TCK
    RSpec.describe "A run" do
      it "passes 55 of the 65 scenarios with the in-memory provider and skips the rest" do
        run = run_suite(capabilities: Helpers::IN_MEMORY_CAPABILITIES)

        expect(failures(run)).to be_empty
        expect(tally(run)).to eq(passed: 55, failed: 0, skipped: 10)
      end

      it "passes 62 with a provider that has a lifecycle and can lose its backend" do
        run = run_suite(controllable_config)

        expect(failures(run)).to be_empty
        expect(tally(run)).to eq(passed: 62, failed: 0, skipped: 3)
      end

      it "skips a scenario unless all its capabilities are claimed, and names the missing ones" do
        stale = run_suite(only: /\A\z/).scenarios.find { |scenario| scenario.tags.include?("@stale") }

        expect(stale.reason).to eq("not claimed: @events @stale")
      end

      describe "with a provider that gets a basic scenario wrong" do
        let(:wrong_unknown_flag) do
          control = InMemoryControl.new
          lambda do
            control.new_provider.tap do |provider|
              def provider.fetch_string_value(**arguments)
                super.tap { |details| details.error_code = "GENERAL" if details.error_code == "FLAG_NOT_FOUND" }
              end
            end
          end
        end

        it "fails that scenario, with the step and both values" do
          run = run_suite(new_provider: wrong_unknown_flag)

          expect(failures(run)).to contain_exactly(
            a_string_matching(/\Agherkin\/errors.feature:\d+ An unknown flag key returns the code default: /) &
            a_string_ending_with('step "the error-code should be "FLAG_NOT_FOUND"": ' \
              'the error code should be "FLAG_NOT_FOUND" (String), but is "GENERAL" (String) (error: GENERAL)')
          )
        end
      end

      it "fails a claimed capability that the provider gets wrong" do
        run = run_suite(capabilities: %i[numeric_coercion])

        expect(tally(run)).to include(failed: 2)
        expect(failures(run).join).to include("An integral float requested as an integer is coerced without loss")
      end

      it "runs the scenarios of a claimed capability" do
        run = run_suite(capabilities: %i[object])

        expect(run.scenarios.select { |s| s.tags == ["@object"] }.map(&:status)).to all(eq(:passed))
      end

      describe "and a scenario that is tried again" do
        def metadata(run) = run.scenarios.find { |scenario| scenario.path == "gherkin/metadata.feature" }

        def failing_once(exception)
          control = InMemoryControl.new
          attempts = 0
          run = Run.new(build_config(control:, new_provider: lambda do
            attempts += 1
            raise exception, "only the first time" if attempts == 1

            control.new_provider
          end))
          [run, metadata(run)]
        end

        it "stays failed" do
          run, scenario = failing_once(RuntimeError)

          expect { run.run(scenario) }.to raise_error(Error, /only the first time/)
          expect { run.run(scenario) }.to raise_error(Error, /only the first time/)
          expect(scenario.status).to eq(:failed)
        end

        it "stays failed when the first attempt ended with something that is no StandardError" do
          breakdown = Class.new(Exception) # rubocop:disable Lint/InheritException
          run, scenario = failing_once(breakdown)

          expect { run.run(scenario) }.to raise_error(breakdown)
          expect(scenario.status).to eq(:failed)
          expect { run.run(scenario) }.to raise_error(Error, "it started and did not finish")
          expect(scenario.status).to eq(:failed)
        end

        it "fails when a later attempt fails" do
          control = InMemoryControl.new
          attempts = 0
          run = Run.new(build_config(control:, new_provider: -> { ((attempts += 1) == 1) ? control.new_provider : nil }))
          scenario = metadata(run)

          run.run(scenario)
          expect { run.run(scenario) }.to raise_error(Error, /returned no provider/)
          expect(scenario.status).to eq(:failed)
        end
      end

      describe "with a provider that hangs" do
        def hanging(method)
          control = ControllableControl.new
          controllable_config(control:, ready_timeout: 0.1, capabilities: [], new_provider: lambda do
            control.new_provider.tap { |provider| provider.define_singleton_method(method) { |*, **| sleep } }
          end)
        end

        it "cuts off init" do
          run = run_suite(hanging(:init), only: /identifies itself/)

          expect(failures(run).join).to include('step "a stable provider": initializing the provider did not finish within 0.1 s')
        end

        it "cuts off an evaluation" do
          run = run_suite(hanging(:fetch_string_value), only: /unknown flag key/)

          expect(failures(run).join).to include("the evaluation did not finish within 0.1 s")
        end

        it "cuts off shutdown" do
          run = run_suite(hanging(:shutdown), only: /identifies itself/)

          expect(failures(run).join).to include("shutting the provider down after the scenario did not finish within 0.1 s")
        end

        it "cuts off the factory" do
          run = run_suite(new_provider: -> { sleep }, ready_timeout: 0.1, only: /identifies itself/)

          expect(failures(run).join).to include("creating the provider did not finish within 0.1 s")
        end
      end

      describe "that claims @lifecycle" do
        it "fails its scenarios for a provider without init" do
          run = run_suite(capabilities: %i[lifecycle])

          expect(tally(run)).to include(failed: 2)
          expect(failures(run)).to all(include("@lifecycle is claimed, but the provider has no init"))
        end

        it "fails its scenarios for a provider without shutdown" do
          control = ControllableControl.new
          run = run_suite(controllable_config(control:, capabilities: %i[lifecycle], new_provider: lambda do
            control.new_provider.tap { |provider| provider.singleton_class.undef_method(:shutdown) }
          end))

          expect(tally(run)).to include(failed: 2)
          expect(failures(run)).to all(include("the provider has no shutdown"))
        end
      end
    end
  end
end
