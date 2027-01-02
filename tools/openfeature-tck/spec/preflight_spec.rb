# frozen_string_literal: true

require "spec_helper"

module OpenFeature
  module TCK
    RSpec.describe "Preflight" do
      def check(files: Assets.files, **options)
        Preflight.check(build_config(**options), Scenario.compile(files))
      end

      def changed(file, from, to)
        files = Assets.files
        files.merge(file => files.fetch(file).sub(from, to))
      end

      it "accepts the canonical scenarios with nothing claimed" do
        expect { check }.not_to raise_error
      end

      it "refuses a tag it does not know" do
        files = changed("gherkin/metadata.feature", "  Scenario:", "  @telepathy\n  Scenario:")

        expect { check(files:) }.to raise_error(Error, /metadata.feature:\d+ .* carries @telepathy, which this suite does not know/)
      end

      it "refuses a reserved tag" do
        files = changed("gherkin/metadata.feature", "  Scenario:", "  @caching\n  Scenario:")

        expect { check(files:) }.to raise_error(Error, /carries @caching, which is reserved/)
      end

      it "refuses a capability without a scenario" do
        files = Assets.files.except("gherkin/reason.feature")

        expect { check(files:) }.to raise_error(Error, "no scenario carries @standard-reasons")
      end

      it "refuses a capability that does not exist" do
        expect { check(capabilities: %i[object objects]) }.to raise_error(Error, "there is no capability :objects")
      end

      it "refuses the reserved capability" do
        expect { check(capabilities: %i[caching]) }.to raise_error(Error, ":caching is reserved: no scenario can test it yet")
      end

      it "refuses a claim no scenario can test, and names what to add" do
        expect { check(capabilities: %i[events]) }.to raise_error(Error,
          ":events is claimed, but no scenario can test it without @configuration-change (:configuration_change), or @stale (:stale)")
      end

      it "accepts the claim once it can be tested" do
        expect { check(capabilities: %i[events configuration_change]) }.not_to raise_error
      end

      it "refuses :unavailable without a factory for such a provider" do
        expect { check(capabilities: %i[lifecycle unavailable], new_unavailable_provider: nil) }
          .to raise_error(Error, ":unavailable is claimed, so new_unavailable_provider is needed")
      end

      it "refuses :stale without a control that can disconnect" do
        expect { check(capabilities: %i[events stale]) }
          .to raise_error(Error, ":stale is claimed, so the control needs disconnect and reconnect")
      end

      it "refuses a control that does not say how it changes the backend" do
        control = Struct.new(:prepare_scenario, :change_flag, :new_provider).new

        expect { check(control:) }.to raise_error(Error, /the control has no backend_type/)
      end

      it "refuses a control that cannot change a flag" do
        control = Struct.new(:backend_type, :prepare_scenario, :new_provider).new

        expect { check(control:) }.to raise_error(Error, "the control has no change_flag")
      end

      def deviation(**subject) = KnownDeviation.new(summary: "drops it", **subject)

      it "refuses a known deviation for a claimed capability" do
        expect { check(capabilities: %i[object], known_deviations: [deviation(capability: :object)]) }
          .to raise_error(Error, 'the known deviation "drops it" names :object, which is claimed and has to pass')
      end

      it "refuses a known deviation for a capability that does not exist" do
        expect { check(known_deviations: [deviation(capability: :objects)]) }.to raise_error(Error, /names :objects, which is no capability/)
      end

      it "refuses a known deviation for an unknown scenario, and for one that is not basic" do
        ["No such scenario", "Resolve a structured value"].each do |scenario|
          expect { check(known_deviations: [deviation(scenario:)]) }
            .to raise_error(Error, /names "#{scenario}", which is not a basic scenario/)
        end
      end

      it "accepts a known deviation for an unclaimed capability and for a basic scenario" do
        deviations = [deviation(capability: :object), deviation(scenario: "Resolve values")]

        expect { check(known_deviations: deviations) }.not_to raise_error
      end

      it "refuses a known deviation that says nothing or names nothing" do
        expect { KnownDeviation.new(summary: " ", capability: :object) }.to raise_error(ArgumentError, /what is wrong/)
        expect { KnownDeviation.new(summary: "x") }.to raise_error(ArgumentError, /a capability or a scenario/)
        expect { KnownDeviation.new(summary: "x", capability: :object, scenario: "y") }.to raise_error(ArgumentError)
      end

      it "refuses a known deviation whose issue is no complete address" do
        ["#12", "issues/12", "example.org/12", "file:///home/me/issue.md", "https://", "see issue 12"].each do |issue|
          expect { deviation(capability: :object, issue:) }.to raise_error(ArgumentError, /has to be a complete address, not "#{issue}"/)
        end
        expect { deviation(capability: :object, issue: URI("https://example.org/12")) }.not_to raise_error
      end

      it "refuses a factory that is none" do
        expect { check(new_provider: :a_provider) }.to raise_error(Error, "new_provider has to be callable")
      end
    end
  end
end
