# frozen_string_literal: true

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

  context "response processing" do
    let(:v2) { OpenFeature::Flagd::Provider::Grpc::Evaluation::V2 }

    def process(response, default_value = "code-default")
      client.send(:process_request, default_value) { response }.to_h
    end

    it "uses the code default when there's no value, whatever the reason" do
      %w[DEFAULT DISABLED OFF_BY_POLICY STATIC].each do |reason|
        expect(process(v2::ResolveStringResponse.new(reason: reason))).to include(
          value: "code-default", variant: nil, reason: reason, error_code: nil
        )
      end
    end

    it "keeps the value when there's a variant with a DEFAULT or DISABLED reason" do
      %w[DEFAULT DISABLED].each do |reason|
        response = v2::ResolveStringResponse.new(value: "on-value", variant: "on", reason: reason)
        expect(process(response)).to include(value: "on-value", variant: "on", reason: reason)
      end
    end

    it "keeps zero values" do
      response = v2::ResolveBooleanResponse.new(value: false, variant: "off", reason: "STATIC")
      expect(process(response, true)).to include(value: false, variant: "off")
    end

    it "returns flag metadata" do
      response = v2::ResolveStringResponse.new(
        value: "on-value", variant: "on", reason: "BETA",
        metadata: Google::Protobuf::Struct.from_hash({"details" => "beta list", "rank" => 1, "vip" => true})
      )
      expect(process(response)[:flag_metadata]).to eq({"details" => "beta list", "rank" => 1.0, "vip" => true})
    end
  end

  context "EvaluationContext transformation" do
    subject { client.send(:prepare_evaluation_context, evaluation_context) }
    let(:evaluation_context) { OpenFeature::SDK::EvaluationContext.new(**fields) }

    context "No context" do
      let(:evaluation_context) { nil }

      it do
        expect(subject).to be nil
      end
    end

    context "targeting_key transformation to targetingKey" do
      let(:fields) { {targeting_key: "example"} }
      let(:expected) { Google::Protobuf::Struct.from_hash({targetingKey: "example"}.transform_keys(&:to_s)) }

      it do
        expect(subject).to eq(expected)
      end
    end
  end

  context "Configuration options" do
    context "target_uri" do
      it "uses target_uri when provided" do
        config = OpenFeature::Flagd::Provider::Configuration.new(
          host: "localhost",
          port: 8013,
          target_uri: "envoy://xds"
        )
        client = described_class.new(configuration: config)
        address = client.send(:server_address, config)
        expect(address).to eq("envoy://xds")
      end

      it "uses host:port when target_uri is not provided" do
        config = OpenFeature::Flagd::Provider::Configuration.new(
          host: "localhost",
          port: 8013
        )
        client = described_class.new(configuration: config)
        address = client.send(:server_address, config)
        expect(address).to eq("localhost:8013")
      end
    end

    context "default_authority" do
      it "is nil by default" do
        config = OpenFeature::Flagd::Provider::Configuration.default_config
        expect(config.default_authority).to be nil
      end

      it "can be set via configuration" do
        config = OpenFeature::Flagd::Provider::Configuration.new(
          host: "localhost",
          port: 8013,
          default_authority: "flagd.example.com"
        )
        expect(config.default_authority).to eq("flagd.example.com")
      end
    end

    context "environment variables" do
      before do
        @original_target_uri = ENV["FLAGD_TARGET_URI"]
        @original_default_authority = ENV["FLAGD_DEFAULT_AUTHORITY"]
      end

      after do
        ENV["FLAGD_TARGET_URI"] = @original_target_uri
        ENV["FLAGD_DEFAULT_AUTHORITY"] = @original_default_authority
      end

      it "reads FLAGD_TARGET_URI from environment" do
        ENV["FLAGD_TARGET_URI"] = "envoy://xds"
        config = OpenFeature::Flagd::Provider::Configuration.environment_variables_config
        expect(config.target_uri).to eq("envoy://xds")
      end

      it "reads FLAGD_DEFAULT_AUTHORITY from environment" do
        ENV["FLAGD_DEFAULT_AUTHORITY"] = "flagd.example.com"
        config = OpenFeature::Flagd::Provider::Configuration.environment_variables_config
        expect(config.default_authority).to eq("flagd.example.com")
      end
    end
  end
end
