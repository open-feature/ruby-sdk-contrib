# frozen_string_literal: true

require "spec_helper"
require "open_feature/sdk"
require "tempfile"
require_relative "../../../../../shared_config/conformance/provider_shared_examples"

# https://openfeature.dev/docs/specification/sections/providers

RSpec.describe OpenFeature::Flagd::Provider do
  before do
    ENV["FLAGD_HOST"] = nil
    ENV["FLAGD_PORT"] = nil
    ENV["FLAGD_TLS"] = nil
    ENV["FLAGD_DEADLINE_MS"] = nil
  end

  subject(:flagd_client) { described_class.build_client }

  describe "conformance" do
    let(:provider) { described_class.build_client }

    it_behaves_like "an OpenFeature provider"
    it_behaves_like "an OpenFeature provider with integer and float support"
  end

  context "#configure" do
    context "when using default configuration" do
      it "defaults deadline_ms to 500" do
        expect(flagd_client.configuration.deadline_ms).to eq(500)
      end
    end

    context "when defining host, port, tls and deadline_ms options of gRPC service it wishes to access with configure method" do
      subject(:explicit_configuration) do
        flagd_client.configure do |config|
          config.host = explicit_host
          config.port = explicit_port
          config.tls = explicit_tls
          config.deadline_ms = explicit_deadline_ms
        end
      end

      let(:explicit_host) { "explicit_host" }
      let(:explicit_port) { 8013 }
      let(:explicit_tls) { false }
      let(:explicit_deadline_ms) { 1000 }

      it "expects configuration to be values set from configure method" do
        explicit_configuration
        expect(flagd_client.configuration.host).to eq(explicit_host)
        expect(flagd_client.configuration.port).to eq(explicit_port)
        expect(flagd_client.configuration.tls).to eq(explicit_tls)
        expect(flagd_client.configuration.deadline_ms).to eq(explicit_deadline_ms)
      end

      context "when defining environment variables" do
        before do
          ENV["FLAGD_HOST"] = "172.16.1.2"
          ENV["FLAGD_PORT"] = "8014"
          ENV["FLAGD_TLS"] = "true"
          ENV["FLAGD_DEADLINE_MS"] = "2000"
        end

        it "uses the explicit configuration" do
          explicit_configuration
          expect(flagd_client.configuration.host).to eq(explicit_host)
          expect(flagd_client.configuration.port).to eq(explicit_port)
          expect(flagd_client.configuration.tls).to eq(explicit_tls)
          expect(flagd_client.configuration.deadline_ms).to eq(explicit_deadline_ms)
        end
      end
    end

    context "when using kwargs-style configuration" do
      subject(:kwargs_configuration) do
        flagd_client.configure(host: kwargs_host, port: kwargs_port, tls: kwargs_tls, deadline_ms: kwargs_deadline_ms)
      end

      let(:kwargs_host) { "kwargs_host" }
      let(:kwargs_port) { 9090 }
      let(:kwargs_tls) { true }
      let(:kwargs_deadline_ms) { 1500 }

      it "expects configuration to be values set from kwargs" do
        kwargs_configuration
        expect(flagd_client.configuration.host).to eq(kwargs_host)
        expect(flagd_client.configuration.port).to eq(kwargs_port)
        expect(flagd_client.configuration.tls).to eq(kwargs_tls)
        expect(flagd_client.configuration.deadline_ms).to eq(kwargs_deadline_ms)
      end
    end

    context "when defining environment variables" do
      let(:env_host) { "172.16.1.2" }
      let(:env_port) { "8014" }
      let(:env_tls) { "true" }
      let(:env_deadline_ms) { "2500" }
      subject(:env_configuration) do
        ENV["FLAGD_HOST"] = env_host
        ENV["FLAGD_PORT"] = env_port
        ENV["FLAGD_TLS"] = env_tls
        ENV["FLAGD_DEADLINE_MS"] = env_deadline_ms
        flagd_client.configuration
      end

      it "uses environment variables when no explicit configuration" do
        env_configuration
        expect(env_configuration.host).to eq(env_host)
        expect(env_configuration.port).to eq(env_port.to_i)
        expect(env_configuration.tls).to eq(env_tls == "true")
        expect(env_configuration.deadline_ms).to eq(env_deadline_ms.to_i)
      end

      it "raises ArgumentError when FLAGD_DEADLINE_MS is not a valid integer" do
        ENV["FLAGD_DEADLINE_MS"] = "invalid"
        expect { flagd_client.configuration }.to raise_error(ArgumentError)
      end
    end
  end

  context "Configuration#root_cert" do
    it "lazily reads root cert contents from root_cert_path" do
      Tempfile.create("test_root_cert.pem") do |file|
        file.write("fake-cert-contents")
        file.flush
        config = OpenFeature::Flagd::Provider::Configuration.new(root_cert_path: file.path)
        expect(config.root_cert).to eq("fake-cert-contents")
      end
    end

    it "returns nil when root_cert_path is nil" do
      config = OpenFeature::Flagd::Provider::Configuration.new(root_cert_path: nil)
      expect(config.root_cert).to be_nil
    end
  end

  # https://openfeature.dev/docs/specification/sections/providers#requirement-211
  context "#metadata" do
    it "metadata name is defined" do
      expect(flagd_client).to respond_to(:metadata)
      expect(flagd_client.metadata).to respond_to(:name)
      expect(flagd_client.metadata.name).to eq("flagd Provider")
    end
  end

  context "OpenFeature SDK integration" do
    before do
      OpenFeature::SDK.configure do |config|
        config.set_provider(OpenFeature::Flagd::Provider.build_client)
      end
    end
    subject(:client) { OpenFeature::SDK.build_client }

    context "get value" do
      it do
        expect(client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false)).to be_falsy
      end

      it do
        expect(client.fetch_integer_value(flag_key: "integer-flag", default_value: 1)).to eq(42)
      end

      it do
        expect(client.fetch_float_value(flag_key: "float-flag", default_value: 1.1)).to eq(4.2)
      end

      it do
        expect(client.fetch_string_value(flag_key: "string-flag", default_value: "lololo")).to eq("lalala")
      end

      it do
        expect(client.fetch_object_value(flag_key: "object-flag", default_value: {"a" => "b"})).to be_a(Hash)
      end
    end

    context "get value with evaluated context" do
      it do
        expect(
          client.fetch_boolean_value(
            flag_key: "boolean-flag-targeting",
            default_value: false,
            evaluation_context: OpenFeature::SDK::EvaluationContext.new(be_true: true)
          )
        ).to be_truthy
      end

      it do
        fetch_value_with_targeting_key = ->(targeting_key) do
          client.fetch_string_value(
            flag_key: "color-palette-experiment",
            default_value: "#b91c1c",
            evaluation_context: OpenFeature::SDK::EvaluationContext.new(targeting_key: targeting_key)
          )
        end

        expect(fetch_value_with_targeting_key.call("alice")).to eq("#b91c1c")
        expect(fetch_value_with_targeting_key.call("bob")).to eq("#4b5563")
        expect(fetch_value_with_targeting_key.call("charlie")).to eq("#0284c7")
        expect(fetch_value_with_targeting_key.call("dave")).to eq("#16a34a")
      end
    end

    context "get details" do
      it do
        expect(client.fetch_boolean_details(flag_key: "boolean-flag", default_value: false).resolution_details.to_h).to include(
          error_code: nil,
          error_message: nil,
          reason: "STATIC",
          value: false,
          variant: "off"
        )
      end

      it do
        expect(client.fetch_integer_details(flag_key: "integer-flag", default_value: 1).resolution_details.to_h).to include(
          error_code: nil,
          error_message: nil,
          reason: "STATIC",
          value: 42,
          variant: "fourty-two"
        )
      end

      it do
        expect(client.fetch_float_details(flag_key: "float-flag", default_value: 1.1).resolution_details.to_h).to include(
          error_code: nil,
          error_message: nil,
          reason: "STATIC",
          value: 4.2,
          variant: "four-point-two"
        )
      end

      it do
        expect(client.fetch_string_details(flag_key: "string-flag", default_value: "lololo").resolution_details.to_h).to include(
          error_code: nil,
          error_message: nil,
          reason: "STATIC",
          value: "lalala",
          variant: "lilili"
        )
      end

      it do
        expect(client.fetch_object_details(flag_key: "object-flag", default_value: {"a" => "b"}).resolution_details.to_h).to include(
          error_code: nil,
          error_message: nil,
          reason: "STATIC",
          variant: "real-object"
        )
      end
    end
  end
end
