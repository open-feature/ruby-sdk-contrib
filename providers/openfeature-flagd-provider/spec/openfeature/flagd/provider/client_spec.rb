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

  context "gRPC status code error mapping" do
    let(:grpc_stub) { instance_double(OpenFeature::Flagd::Provider::Grpc::Evaluation::V2::Service::Stub) }

    before do
      allow(OpenFeature::Flagd::Provider::Grpc::Evaluation::V2::Service::Stub)
        .to receive(:new)
        .and_return(grpc_stub)
      allow(grpc_stub).to receive(:freeze).and_return(grpc_stub)
    end

    {
      GRPC::NotFound => OpenFeature::SDK::Provider::ErrorCode::FLAG_NOT_FOUND,
      GRPC::InvalidArgument => OpenFeature::SDK::Provider::ErrorCode::TYPE_MISMATCH,
      GRPC::DataLoss => OpenFeature::SDK::Provider::ErrorCode::PARSE_ERROR,
      GRPC::Unavailable => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::DeadlineExceeded => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::Internal => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::Unknown => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::PermissionDenied => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::Unauthenticated => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::Cancelled => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::AlreadyExists => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::ResourceExhausted => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::FailedPrecondition => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::Aborted => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::OutOfRange => OpenFeature::SDK::Provider::ErrorCode::GENERAL,
      GRPC::Unimplemented => OpenFeature::SDK::Provider::ErrorCode::GENERAL
    }.each do |exception_class, expected_error_code|
      it "maps #{exception_class} to #{expected_error_code}" do
        grpc_error = exception_class.new("rpc failure")
        allow(grpc_stub).to receive(:resolve_boolean).and_raise(grpc_error)

        details = client.fetch_boolean_value(flag_key: "test-flag", default_value: true)

        expect(details.to_h).to eq(
          value: true,
          reason: OpenFeature::SDK::Provider::Reason::ERROR,
          variant: nil,
          error_code: expected_error_code,
          error_message: grpc_error.message,
          flag_metadata: nil
        )
      end
    end

    it "maps generic GRPC::BadStatus instances using their numeric status code" do
      not_found_status = GRPC::BadStatus.new(GRPC::Core::StatusCodes::NOT_FOUND, "missing flag")
      allow(grpc_stub).to receive(:resolve_string).and_raise(not_found_status)

      expect(client.fetch_string_value(flag_key: "str-flag", default_value: "fallback").to_h).to eq(
        value: "fallback",
        reason: OpenFeature::SDK::Provider::Reason::ERROR,
        variant: nil,
        error_code: OpenFeature::SDK::Provider::ErrorCode::FLAG_NOT_FOUND,
        error_message: not_found_status.message,
        flag_metadata: nil
      )

      aborted_status = GRPC::BadStatus.new(GRPC::Core::StatusCodes::ABORTED, "aborted")
      allow(grpc_stub).to receive(:resolve_string).and_raise(aborted_status)

      expect(client.fetch_string_value(flag_key: "str-flag", default_value: "fallback").to_h).to eq(
        value: "fallback",
        reason: OpenFeature::SDK::Provider::Reason::ERROR,
        variant: nil,
        error_code: OpenFeature::SDK::Provider::ErrorCode::GENERAL,
        error_message: aborted_status.message,
        flag_metadata: nil
      )
    end

    it "maps non-gRPC StandardError exceptions to GENERAL" do
      allow(grpc_stub).to receive(:resolve_boolean).and_raise(StandardError.new("unexpected failure"))

      expect(client.fetch_boolean_value(flag_key: "test-flag", default_value: false).to_h).to eq(
        value: false,
        reason: OpenFeature::SDK::Provider::Reason::ERROR,
        variant: nil,
        error_code: OpenFeature::SDK::Provider::ErrorCode::GENERAL,
        error_message: "unexpected failure",
        flag_metadata: nil
      )
    end

    it "returns default values and mapped error codes across integer, float, string, and object evaluations" do
      allow(grpc_stub).to receive(:resolve_int).and_raise(GRPC::Unavailable.new("unavailable"))
      allow(grpc_stub).to receive(:resolve_float).and_raise(GRPC::InvalidArgument.new("wrong type"))
      allow(grpc_stub).to receive(:resolve_string).and_raise(GRPC::DataLoss.new("corrupt config"))
      allow(grpc_stub).to receive(:resolve_object).and_raise(GRPC::NotFound.new("missing"))

      expect(client.fetch_integer_value(flag_key: "int-flag", default_value: 99).to_h).to include(
        value: 99,
        reason: "ERROR",
        error_code: "GENERAL"
      )
      expect(client.fetch_float_value(flag_key: "float-flag", default_value: 3.14).to_h).to include(
        value: 3.14,
        reason: "ERROR",
        error_code: "TYPE_MISMATCH"
      )
      expect(client.fetch_string_value(flag_key: "str-flag", default_value: "default").to_h).to include(
        value: "default",
        reason: "ERROR",
        error_code: "PARSE_ERROR"
      )
      expect(client.fetch_object_value(flag_key: "obj-flag", default_value: {"k" => "v"}).to_h).to include(
        value: {"k" => "v"},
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
end
