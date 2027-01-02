# frozen_string_literal: true

require "spec_helper"

module OpenFeature
  module TCK
    RSpec.describe "Scenarios" do
      let(:scenarios) { Scenario.compile(Assets.files) }

      def named(name) = scenarios.select { |scenario| scenario.name == name }

      it "are the 65 of the pin, each with an id of its own" do
        expect(scenarios.size).to eq(65)
        expect(scenarios.map(&:id).uniq.size).to eq(65)
      end

      it "are one per row of an outline, at the line of the row" do
        rows = named("Resolve values")

        expect(rows.map(&:id).first).to eq("gherkin/evaluation.feature:32 Resolve values")
        expect(rows.map(&:line)).to eq([32, 33, 34, 35])
      end

      it "carry the background steps and the tags of the feature" do
        stale = named("Losing the backend makes the provider stale, regaining it makes it ready again").first

        expect(stale.tags).to contain_exactly("@events", "@stale")
        expect(stale.steps.first.text).to eq("a stable provider")
        expect(stale).not_to be_basic
      end

      it "keep the table of a step, its header included" do
        table = named("Resolve a structured value").first.steps.last.table

        expect(table.first).to eq(%w[key type value])
        expect(table.size).to eq(4)
      end

      it "are refused when a file does not parse" do
        expect { Scenario.compile("gherkin/broken.feature" => "Feature: x\n  Scenario: y\n    Given z\n  nonsense\n") }
          .to raise_error(Error, /gherkin\/broken.feature does not parse/)
      end
    end
  end
end
