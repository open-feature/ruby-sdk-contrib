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

  context "flag metadata" do
    let(:response_class) { OpenFeature::Flagd::Provider::Grpc::Evaluation::V2::ResolveBooleanResponse }

    it "returns an empty Hash when the response has no metadata" do
      response = response_class.new(value: true, reason: "STATIC", variant: "on")

      resolution_details = client.send(:process_request, false) { response }

      expect(resolution_details[:flag_metadata]).to eq({})
    end

    it "returns an empty Hash for errors" do
      resolution_details = client.send(:process_request, false) { raise GRPC::NotFound, "flag not found" }

      expect(resolution_details.to_h).to include(error_code: "FLAG_NOT_FOUND", flag_metadata: {})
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
          flag_metadata: {}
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
        flag_metadata: {}
      )

      aborted_status = GRPC::BadStatus.new(GRPC::Core::StatusCodes::ABORTED, "aborted")
      allow(grpc_stub).to receive(:resolve_string).and_raise(aborted_status)

      expect(client.fetch_string_value(flag_key: "str-flag", default_value: "fallback").to_h).to eq(
        value: "fallback",
        reason: OpenFeature::SDK::Provider::Reason::ERROR,
        variant: nil,
        error_code: OpenFeature::SDK::Provider::ErrorCode::GENERAL,
        error_message: aborted_status.message,
        flag_metadata: {}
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
        flag_metadata: {}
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

    context "with other common Ruby values" do
      let(:fields) do
        {
          targeting_key: "user-123",
          plan: :enterprise,
          ratio: Rational(3, 2),
          roles: Set[:editor, :reviewer],
          nested: {
            symbol_key: :symbol_val,
            events: [:login, nil, true, 42, 3.5]
          }
        }
      end

      it "converts Symbol, Numeric, Set, and nested structures" do
        expect(prepared_context.to_h).to eq(
          "targetingKey" => "user-123",
          "plan" => "enterprise",
          "ratio" => 1.5,
          "roles" => ["editor", "reviewer"],
          "nested" => {
            "symbol_key" => "symbol_val",
            "events" => ["login", nil, true, 42.0, 3.5]
          }
        )
      end
    end

    context "with unsupported values" do
      let(:fields) { {targeting_key: "user-123", created_at: Time.utc(2026, 5, 1)} }

      it "does not silently convert them" do
        expect { prepared_context }.to raise_error(Google::Protobuf::UnexpectedStructType)
      end
    end
  end

  context "gRPC deadline" do
    let(:v2) { OpenFeature::Flagd::Provider::Grpc::Evaluation::V2 }
    let(:grpc_stub) { double("grpc_stub") }
    let(:expected_deadline) { Time.now + 1.2 }

    before do
      allow(grpc_stub).to receive(:freeze).and_return(grpc_stub)
      allow(v2::Service::Stub).to receive(:new).and_return(grpc_stub)
    end

    it "passes the default 500ms deadline to unary gRPC calls" do
      allow(GRPC::Core::TimeConsts).to receive(:from_relative_time).with(0.5).and_return(expected_deadline)
      response = v2::ResolveBooleanResponse.new(value: true, reason: "STATIC", variant: "on")
      expect(grpc_stub).to receive(:resolve_boolean)
        .with(an_instance_of(v2::ResolveBooleanRequest), deadline: expected_deadline)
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
        response = v2::ResolveBooleanResponse.new(value: true, reason: "STATIC", variant: "on")
        expect(grpc_stub).to receive(:resolve_boolean)
          .with(an_instance_of(v2::ResolveBooleanRequest), deadline: expected_deadline)
          .and_return(response)

        expect(client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false).value).to be(true)
      end

      it "passes deadline to resolve_int" do
        response = v2::ResolveIntResponse.new(value: 42, reason: "STATIC", variant: "fourty-two")
        expect(grpc_stub).to receive(:resolve_int)
          .with(an_instance_of(v2::ResolveIntRequest), deadline: expected_deadline)
          .and_return(response)

        expect(client.fetch_integer_value(flag_key: "integer-flag", default_value: 1).value).to eq(42)
      end

      it "passes deadline to resolve_float" do
        response = v2::ResolveFloatResponse.new(value: 4.2, reason: "STATIC", variant: "four-point-two")
        expect(grpc_stub).to receive(:resolve_float)
          .with(an_instance_of(v2::ResolveFloatRequest), deadline: expected_deadline)
          .and_return(response)

        expect(client.fetch_float_value(flag_key: "float-flag", default_value: 1.1).value).to eq(4.2)
      end

      it "passes deadline to resolve_string" do
        response = v2::ResolveStringResponse.new(value: "lalala", reason: "STATIC", variant: "lilili")
        expect(grpc_stub).to receive(:resolve_string)
          .with(an_instance_of(v2::ResolveStringRequest), deadline: expected_deadline)
          .and_return(response)

        expect(client.fetch_string_value(flag_key: "string-flag", default_value: "default").value).to eq("lalala")
      end

      it "passes deadline to resolve_object" do
        expected_value = {"real" => "value"}
        struct_val = Google::Protobuf::Struct.from_hash(expected_value)
        response = v2::ResolveObjectResponse.new(value: struct_val, reason: "STATIC", variant: "real-object")
        expect(grpc_stub).to receive(:resolve_object)
          .with(an_instance_of(v2::ResolveObjectRequest), deadline: expected_deadline)
          .and_return(response)

        expect(client.fetch_object_value(flag_key: "object-flag", default_value: {}).value).to eq(expected_value)
      end

      it "computes a fresh relative deadline for each RPC call" do
        first_deadline = Time.now + 1.2
        second_deadline = first_deadline + 5
        expect(GRPC::Core::TimeConsts).to receive(:from_relative_time).with(1.2).and_return(first_deadline, second_deadline)

        response = v2::ResolveBooleanResponse.new(value: true, reason: "STATIC", variant: "on")
        expect(grpc_stub).to receive(:resolve_boolean)
          .with(an_instance_of(v2::ResolveBooleanRequest), deadline: first_deadline)
          .ordered
          .and_return(response)
        expect(grpc_stub).to receive(:resolve_boolean)
          .with(an_instance_of(v2::ResolveBooleanRequest), deadline: second_deadline)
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
        response = v2::ResolveBooleanResponse.new(value: true, reason: "STATIC", variant: "on")
        expect(grpc_stub).to receive(:resolve_boolean)
          .with(an_instance_of(v2::ResolveBooleanRequest), deadline: nil)
          .and_return(response)

        expect(client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false).value).to be(true)
      end
    end
  end
end
