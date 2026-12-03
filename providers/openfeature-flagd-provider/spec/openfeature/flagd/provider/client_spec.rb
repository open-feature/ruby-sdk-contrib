# frozen_string_literal: true

require "date"
require "time"
require "uri"
require "spec_helper"

# https://openfeature.dev/docs/specification/sections/providers
RSpec.describe OpenFeature::Flagd::Provider::Client do
  let(:configuration) { OpenFeature::Flagd::Provider::Configuration.default_config }
  subject(:client) { described_class.new(configuration: configuration) }

  context "https://openfeature.dev/docs/specification/sections/providers#requirement-211" do
    it do
      expect(client).to respond_to(:metadata)
      expect(client.metadata).to respond_to(:name)
      expect(client.metadata.name).to eq("flagd Provider")
      expect(Ractor.shareable?(client.metadata)).to be(true)
    end
  end

  context "https://openfeature.dev/docs/specification/sections/providers#requirement-221|222" do
    it do
      expect(client).to respond_to(:fetch_boolean_value).with_keywords(:flag_key, :default_value, :evaluation_context)
      expect(client).to respond_to(:fetch_integer_value).with_keywords(:flag_key, :default_value, :evaluation_context)
      expect(client).to respond_to(:fetch_float_value).with_keywords(:flag_key, :default_value, :evaluation_context)
      expect(client).to respond_to(:fetch_string_value).with_keywords(:flag_key, :default_value, :evaluation_context)
      expect(client).to respond_to(:fetch_object_value).with_keywords(:flag_key, :default_value, :evaluation_context)
    end
  end

  context "https://openfeature.dev/docs/specification/sections/providers#requirement-223|224|225|226" do
    it do
      expect(client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false).to_h).to include(
        error_code: nil,
        error_message: nil,
        reason: "STATIC",
        value: false,
        variant: "off"
      )
    end

    it do
      expect { client.fetch_number_value(flag_key: "integer-flag", default_value: 1) }.to raise_error(StandardError)
    end

    it do
      expect(client.fetch_integer_value(flag_key: "integer-flag", default_value: 1).to_h).to include(
        error_code: nil,
        error_message: nil,
        reason: "STATIC",
        value: 42,
        variant: "fourty-two"
      )
    end

    it do
      expect(client.fetch_float_value(flag_key: "float-flag", default_value: 1.1).to_h).to include(
        error_code: nil,
        error_message: nil,
        reason: "STATIC",
        value: 4.2,
        variant: "four-point-two"
      )
    end

    it do
      expect(client.fetch_string_value(flag_key: "string-flag", default_value: "lololo").to_h).to include(
        error_code: nil,
        error_message: nil,
        reason: "STATIC",
        value: "lalala",
        variant: "lilili"
      )
    end

    it do
      resolution_details = client.fetch_object_value(flag_key: "object-flag", default_value: {"a" => "b"})
      expect(resolution_details.to_h).to include(
        error_code: nil,
        error_message: nil,
        reason: "STATIC",
        variant: "real-object"
      )
      expect(resolution_details[:value]).to include("real" => "value")
    end
  end

  context "https://openfeature.dev/docs/specification/sections/providers#requirement-227" do
    it do
      expect(client.fetch_boolean_value(flag_key: "some-non-existant-flag", default_value: false).to_h).to include(
        value: false,
        variant: nil,
        reason: "ERROR",
        error_code: "FLAG_NOT_FOUND"
      )
    end
  end

  context "EvaluationContext transformation" do
    subject(:prepared_context) { client.send(:prepare_evaluation_context, evaluation_context) }
    let(:evaluation_context) { OpenFeature::SDK::EvaluationContext.new(**fields) }

    context "No context" do
      let(:evaluation_context) { nil }

      it do
        expect(prepared_context).to be nil
      end
    end

    context "targeting_key transformation to targetingKey" do
      let(:fields) { {targeting_key: "example"} }
      let(:expected) { Google::Protobuf::Struct.from_hash({targetingKey: "example"}.transform_keys(&:to_s)) }

      it do
        expect(prepared_context).to eq(expected)
      end

      it "does not mutate the caller's evaluation context across repeated calls" do
        nested = {role: :admin}
        tags = [:beta]
        ctx = OpenFeature::SDK::EvaluationContext.new(targeting_key: "example", user: nested, tags: tags)
        original_fields = ctx.fields.dup

        first_result = client.send(:prepare_evaluation_context, ctx)
        second_result = client.send(:prepare_evaluation_context, ctx)

        expect(ctx.targeting_key).to eq("example")
        expect(ctx.fields).to eq(original_fields)
        expect(ctx.fields).not_to have_key("targetingKey")
        expect(nested).to eq({role: :admin})
        expect(tags).to eq([:beta])
        expect(first_result).to eq(second_result)
        expect(second_result.to_h).to eq(
          "targetingKey" => "example",
          "user" => {"role" => "admin"},
          "tags" => ["beta"]
        )
      end

      it "handles a frozen evaluation context and frozen fields without error" do
        ctx = OpenFeature::SDK::EvaluationContext.new(targeting_key: "frozen-user", active: true)
        ctx.fields.freeze
        ctx.freeze

        result = client.send(:prepare_evaluation_context, ctx)
        expect(result.to_h).to eq("targetingKey" => "frozen-user", "active" => true)
      end
    end

    context "without targeting_key" do
      let(:fields) { {be_true: true} }

      it "omits targetingKey rather than setting it to nil" do
        expect(prepared_context.to_h).to eq("be_true" => true)
      end
    end

    context "with Time and other common Ruby values" do
      let(:timestamp) { Time.utc(2026, 5, 1, 12, 30, 45) }
      let(:date) { Date.new(2026, 5, 1) }
      let(:datetime) { DateTime.new(2026, 5, 1, 12, 30, 45, "+02:00") }
      let(:fields) do
        {
          targeting_key: "user-123",
          created_at: timestamp,
          signup_date: date,
          last_seen: datetime,
          plan: :enterprise,
          ratio: Rational(3, 2),
          roles: Set[:editor, :reviewer],
          homepage: URI("https://openfeature.dev"),
          nested: {
            symbol_key: :symbol_val,
            nested_time: timestamp,
            events: [timestamp, :login, nil, true, 42, 3.5]
          }
        }
      end

      it "converts Time, Date, DateTime, Symbol, Numeric, Set, URI, and nested structures" do
        expect(prepared_context.to_h).to eq(
          "targetingKey" => "user-123",
          "created_at" => "2026-05-01T12:30:45Z",
          "signup_date" => "2026-05-01",
          "last_seen" => "2026-05-01T12:30:45+02:00",
          "plan" => "enterprise",
          "ratio" => 1.5,
          "roles" => ["editor", "reviewer"],
          "homepage" => "https://openfeature.dev",
          "nested" => {
            "symbol_key" => "symbol_val",
            "nested_time" => "2026-05-01T12:30:45Z",
            "events" => ["2026-05-01T12:30:45Z", "login", nil, true, 42.0, 3.5]
          }
        )
      end
    end
  end
end
