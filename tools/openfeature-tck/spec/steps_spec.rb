# frozen_string_literal: true

require "spec_helper"

module OpenFeature
  module TCK
    RSpec.describe "A step" do
      # The failures of the scenarios whose name matches, with a provider that is changed to be wrong.
      def failures_with(only, control: ControllableControl.new, **options, &change)
        new_provider = -> { control.new_provider.tap { |provider| change&.call(provider) } }
        run = run_suite(controllable_config(control:, new_provider:, event_timeout: 0.2, **options), only:)
        failures(run).join("\n")
      end

      # Defines a method of one provider that gets what the original would return.
      def answer(provider, method, &wrong)
        provider.define_singleton_method(method) { |**arguments| super(**arguments).tap { |details| wrong.call(details) } }
      end

      it "fails for a wrong variant" do
        text = failures_with(/name the variant/) { |p| answer(p, :fetch_string_value) { |d| d.variant = "other" } }

        expect(text).to include('the variant should be "greeting" (String), but is "other" (String)')
      end

      it "fails for a wrong reason" do
        text = failures_with(/resolves statically/) { |p| answer(p, :fetch_string_value) { |d| d.reason = "CACHED" } }

        expect(text).to include('the reason should be "STATIC" (String), but is "CACHED" (String)')
      end

      it "fails for a provider that drops the context" do
        text = failures_with(/A matching evaluation context/) do |provider|
          provider.define_singleton_method(:fetch_string_value) { |**arguments| super(**arguments.merge(evaluation_context: nil)) }
        end

        expect(text).to include('the value should be "hit" (String), but is "miss" (String)')
      end

      it "fails for a wrong member of an object" do
        text = failures_with(/Resolve a structured value/) do |p|
          answer(p, :fetch_object_value) { |d| d.value = d.value.merge("imagesPerPage" => "100") }
        end

        expect(text).to include('"imagesPerPage" should be 100 (Integer), but is "100" (String)')
      end

      it "compares the members of an object by value" do
        text = failures_with(/Resolve a structured value/) do |p|
          answer(p, :fetch_object_value) { |d| d.value = d.value.merge("imagesPerPage" => 100.0) }
        end

        expect(text).to be_empty
      end

      it "fails for an empty name" do
        text = failures_with(/identifies itself/) do |provider|
          provider.define_singleton_method(:metadata) { OpenFeature::SDK::Provider::ProviderMetadata.new(name: " ") }
        end

        expect(text).to include('step "the provider metadata name should not be empty": the name is empty')
      end

      it "fails for a change that is signalled and not applied" do
        text = failures_with(/configuration change/) do |provider|
          provider.define_singleton_method(:change_flag) do
            emit_event(OpenFeature::SDK::ProviderEvent::PROVIDER_CONFIGURATION_CHANGED, flags_changed: ["changing-flag"])
          end
        end

        expect(text).to include('the value is still "foo" (String)')
      end

      it "fails for a change event without the key of the flag" do
        text = failures_with(/configuration change/) do |provider|
          provider.define_singleton_method(:change_flag) do
            emit_event(OpenFeature::SDK::ProviderEvent::PROVIDER_CONFIGURATION_CHANGED, flags_changed: ["another-flag"])
          end
        end

        expect(text).to include('the event names ["another-flag"], not "changing-flag"')
      end

      # A lost backend that is reported as stale, but leaves the client ready. Stale again after the given time.
      def flickering(stale_again_after: nil)
        control = ControllableControl.new
        control.define_singleton_method(:disconnect) do
          @provider.emit_event(OpenFeature::SDK::ProviderEvent::PROVIDER_STALE)
          @provider.emit_event(OpenFeature::SDK::ProviderEvent::PROVIDER_READY)
          Thread.new { sleep(stale_again_after) && @provider.emit_event(OpenFeature::SDK::ProviderEvent::PROVIDER_STALE) } if stale_again_after
        end
        control
      end

      it "fails for a client that is not in the state" do
        text = failures_with(/makes the provider stale/, control: flickering, ready_timeout: 0.3)

        expect(text).to include('step "the client should be in stale state": the client is READY, not STALE, after 0.3 s')
      end

      it "waits the ready timeout for the state, not the event timeout" do
        text = failures_with(/makes the provider stale/, control: flickering(stale_again_after: 0.4))

        expect(text).to be_empty
      end

      # The scenarios of the metadata or lifecycle feature, with one text replaced.
      def failures_of_changed(feature, from, to, **options)
        path = "gherkin/#{feature}.feature"
        files = Assets.files
        run = Run.new(controllable_config(**options), files.merge(path => files.fetch(path).gsub(from, to)))
        run.scenarios.select { |scenario| scenario.path == path && scenario.status != :skipped }.each do |scenario|
          run.run(scenario)
        rescue Error
          # the scenario keeps its failure
        end
        failures(run).join("\n")
      end

      # A provider that takes its time to find out that its backend is gone.
      def slow_to_fail(seconds)
        control = ControllableControl.new
        factory = lambda do
          control.new_unavailable_provider.tap do |provider|
            provider.define_singleton_method(:init) { |*| sleep(seconds) && super() }
          end
        end
        {control:, new_unavailable_provider: factory}
      end

      it "waits as long as the step says, whatever the event timeout is" do
        run = run_suite(controllable_config(event_timeout: 0.1, **slow_to_fail(0.3)), only: /reports an error/)

        expect(failures(run)).to be_empty
      end

      it "waits no longer than the step says" do
        text = failures_of_changed("lifecycle", "within 10000ms", "within 50ms", event_timeout: 5, **slow_to_fail(0.3))

        expect(text).to include('step "the error event handler should have been executed within 50ms": no error event within 0.05 s')
      end

      it "fails a shutdown that takes longer than the step allows" do
        control = ControllableControl.new
        factory = lambda do
          control.new_unavailable_provider.tap { |p| p.define_singleton_method(:shutdown) { sleep 0.1 } }
        end
        text = failures_of_changed("lifecycle", "completed within 10000ms", "completed within 50ms",
          control:, new_unavailable_provider: factory)

        expect(text).to match(/step "the shutdown should have completed within 50ms": the shutdown took 1\d\d ms/)
      end

      it "fails \"no exception\" when nothing was called" do
        name = "Then the provider metadata name should not be empty"
        text = failures_of_changed("metadata", name, "#{name}\n    And no exception should have been thrown")

        expect(text).to include('step "no exception should have been thrown": the scenario did not call the provider')
      end

      it "fails when no event comes within the event timeout" do
        text = failures_with(/configuration change/) { |p| p.define_singleton_method(:change_flag) {} }

        expect(text).to include("no change event within 0.2 s")
      end

      it "fails when a lost backend is not reported as stale" do
        control = ControllableControl.new
        control.define_singleton_method(:disconnect) {}

        expect(failures_with(/makes the provider stale/, control:)).to include("no stale event within 0.2 s")
      end

      it "fails when the provider does not become ready again" do
        control = ControllableControl.new
        control.define_singleton_method(:reconnect) {}

        expect(failures_with(/makes the provider stale/, control:)).to include("no ready event within 0.2 s")
      end

      it "fails for a provider that never says it is ready" do
        text = failures_with(/identifies itself/, ready_timeout: 0.2) { |p| p.define_singleton_method(:init) { |*| nil } }

        expect(text).to include("no ready event within 0.2 s, the provider is NOT_READY")
      end

      it "fails for a provider that cannot initialize, with its message" do
        text = failures_with(/identifies itself/) { |p| p.define_singleton_method(:init) { |*| raise "no such host" } }

        expect(text).to include('step "a stable provider": Provider ControllableProvider initialization failed: no such host')
      end

      it "fails for a shutdown that throws" do
        text = failures_with(/Shutting down a provider twice/) do |provider|
          calls = 0
          provider.define_singleton_method(:shutdown) { raise "already closed" if (calls += 1) == 2 }
        end

        expect(text).to include('step "no exception should have been thrown": the shutdown raised RuntimeError: already closed')
      end

      it "fails for a provider that cannot be initialized again" do
        text = failures_with(/can be initialized again/) do |provider|
          provider.define_singleton_method(:init) { |*| @initialized ? nil : (@initialized = true) && super() }
        end

        expect(text).to include("the value should be true (TrueClass), but is false (FalseClass) (error: PROVIDER_NOT_READY)")
      end

      it "initializes again with what init accepts" do
        received = []
        text = failures_with(/can be initialized again/) do |provider|
          provider.define_singleton_method(:init) do |context, domain:|
            received << [context.class, domain]
            super(context)
          end
        end

        expect(text).to be_empty
        # Through the SDK and then directly, with the same arguments.
        expect(received).to eq([[NilClass, "test"]] * 2)
      end

      it "tells an Integer from a Float, which == does not" do
        # The client of SDK 0.8 already replaces a value of another class, so only the step itself can be asked.
        steps = ScenarioRun.new(build_config, Scenario.compile(Assets.files).first)
        steps.instance_variable_set(:@details, OpenFeature::SDK::Provider::ResolutionDetails.new(value: 10))

        expect { steps.send(:expect_detail, "the value", 10.0, 10) }
          .to raise_error(Error, "the value should be 10.0 (Float), but is 10 (Integer)")
      end

      it "fails for a step that no definition matches" do
        files = Assets.files
        feature = "gherkin/metadata.feature"
        files = files.merge(feature => files.fetch(feature).sub("the provider metadata name", "the provider nickname"))
        run = Run.new(build_config, files)
        scenario = run.scenarios.find { |s| s.path == feature }

        expect { run.run(scenario) }.to raise_error(Error, /"the provider nickname should not be empty": 0 step definitions match/)
      end

      it "keeps its definitions to the suite" do
        expect { OpenFeature::TCK::ScenarioRun }.to raise_error(NameError, /private constant/)
        expect { ScenarioRun::STEPS }.to raise_error(NameError, /private constant/)
        expect { OpenFeature::TCK::CAPABILITIES }.to raise_error(NameError, /private constant/)
        expect { ScenarioRun.step(/a step/) {} }.to raise_error(NoMethodError, /private method/)
      end
    end
  end
end
