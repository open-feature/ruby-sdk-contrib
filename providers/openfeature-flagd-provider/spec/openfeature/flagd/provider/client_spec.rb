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

  context "gRPC deadline" do
    let(:grpc_stub) { double("grpc_stub") }
    let(:expected_deadline) { Time.now + 1.2 }

    before do
      allow(grpc_stub).to receive(:freeze).and_return(grpc_stub)
      allow(Grpc::Evaluation::V2::Service::Stub).to receive(:new).and_return(grpc_stub)
    end

    it "passes the default 500ms deadline to unary gRPC calls" do
      allow(GRPC::Core::TimeConsts).to receive(:from_relative_time).with(0.5).and_return(expected_deadline)
      response = Grpc::Evaluation::V2::ResolveBooleanResponse.new(value: true, reason: "STATIC", variant: "on")
      expect(grpc_stub).to receive(:resolve_boolean)
        .with(an_instance_of(Grpc::Evaluation::V2::ResolveBooleanRequest), deadline: expected_deadline)
        .and_return(response)

      result = client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false)
      expect(result.to_h).to include(value: true, reason: "STATIC", variant: "on", error_code: nil)
    end

    context "with custom deadline_ms" do
      let(:configuration) do
        OpenFeature::Flagd::Provider::Configuration.default_config.merge(
          OpenFeature::Flagd::Provider::Configuration.new(deadline_ms: 1200)
        )
      end

      before do
        allow(GRPC::Core::TimeConsts).to receive(:from_relative_time).with(1.2).and_return(expected_deadline)
      end

      it "passes deadline to resolve_boolean" do
        response = Grpc::Evaluation::V2::ResolveBooleanResponse.new(value: true, reason: "STATIC", variant: "on")
        expect(grpc_stub).to receive(:resolve_boolean)
          .with(an_instance_of(Grpc::Evaluation::V2::ResolveBooleanRequest), deadline: expected_deadline)
          .and_return(response)

        expect(client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false).value).to be(true)
      end

      it "passes deadline to resolve_int" do
        response = Grpc::Evaluation::V2::ResolveIntResponse.new(value: 42, reason: "STATIC", variant: "fourty-two")
        expect(grpc_stub).to receive(:resolve_int)
          .with(an_instance_of(Grpc::Evaluation::V2::ResolveIntRequest), deadline: expected_deadline)
          .and_return(response)

        expect(client.fetch_integer_value(flag_key: "integer-flag", default_value: 1).value).to eq(42)
      end

      it "passes deadline to resolve_float" do
        response = Grpc::Evaluation::V2::ResolveFloatResponse.new(value: 4.2, reason: "STATIC", variant: "four-point-two")
        expect(grpc_stub).to receive(:resolve_float)
          .with(an_instance_of(Grpc::Evaluation::V2::ResolveFloatRequest), deadline: expected_deadline)
          .and_return(response)

        expect(client.fetch_float_value(flag_key: "float-flag", default_value: 1.1).value).to eq(4.2)
      end

      it "passes deadline to resolve_string" do
        response = Grpc::Evaluation::V2::ResolveStringResponse.new(value: "lalala", reason: "STATIC", variant: "lilili")
        expect(grpc_stub).to receive(:resolve_string)
          .with(an_instance_of(Grpc::Evaluation::V2::ResolveStringRequest), deadline: expected_deadline)
          .and_return(response)

        expect(client.fetch_string_value(flag_key: "string-flag", default_value: "default").value).to eq("lalala")
      end

      it "passes deadline to resolve_object" do
        expected_value = {"real" => "value"}
        struct_val = Google::Protobuf::Struct.from_hash(expected_value)
        response = Grpc::Evaluation::V2::ResolveObjectResponse.new(value: struct_val, reason: "STATIC", variant: "real-object")
        expect(grpc_stub).to receive(:resolve_object)
          .with(an_instance_of(Grpc::Evaluation::V2::ResolveObjectRequest), deadline: expected_deadline)
          .and_return(response)

        expect(client.fetch_object_value(flag_key: "object-flag", default_value: {}).value).to eq(expected_value)
      end

      it "computes a fresh relative deadline for each RPC call" do
        first_deadline = Time.now + 1.2
        second_deadline = first_deadline + 5
        expect(GRPC::Core::TimeConsts).to receive(:from_relative_time).with(1.2).and_return(first_deadline, second_deadline)

        response = Grpc::Evaluation::V2::ResolveBooleanResponse.new(value: true, reason: "STATIC", variant: "on")
        expect(grpc_stub).to receive(:resolve_boolean)
          .with(an_instance_of(Grpc::Evaluation::V2::ResolveBooleanRequest), deadline: first_deadline)
          .ordered
          .and_return(response)
        expect(grpc_stub).to receive(:resolve_boolean)
          .with(an_instance_of(Grpc::Evaluation::V2::ResolveBooleanRequest), deadline: second_deadline)
          .ordered
          .and_return(response)

        client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false)
        client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false)
      end

      it "returns default value with GENERAL error when deadline is exceeded" do
        allow(grpc_stub).to receive(:resolve_boolean).and_raise(GRPC::DeadlineExceeded.new("deadline exceeded"))

        result = client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false)
        expect(result.to_h).to include(
          value: false,
          reason: "ERROR",
          variant: nil,
          error_code: "GENERAL"
        )
        expect(result.error_message).to include("deadline exceeded")
      end
    end

    context "when deadline_ms is nil" do
      let(:configuration) do
        OpenFeature::Flagd::Provider::Configuration.new(host: "localhost", port: 8013, tls: false, deadline_ms: nil)
      end

      it "passes nil deadline without calling TimeConsts.from_relative_time" do
        expect(GRPC::Core::TimeConsts).not_to receive(:from_relative_time)
        response = Grpc::Evaluation::V2::ResolveBooleanResponse.new(value: true, reason: "STATIC", variant: "on")
        expect(grpc_stub).to receive(:resolve_boolean)
          .with(an_instance_of(Grpc::Evaluation::V2::ResolveBooleanRequest), deadline: nil)
          .and_return(response)

        expect(client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false).value).to be(true)
      end
    end
  end
end
