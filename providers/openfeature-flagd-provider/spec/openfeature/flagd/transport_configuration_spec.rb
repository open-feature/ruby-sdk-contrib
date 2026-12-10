# frozen_string_literal: true

require "spec_helper"

RSpec.describe "flagd transport configuration" do
  let(:configuration_class) { OpenFeature::Flagd::Provider::Configuration }
  let(:client_class) { OpenFeature::Flagd::Provider::Client }
  let(:client) { client_class.allocate }

  describe OpenFeature::Flagd::Provider::Configuration do
    around do |example|
      keys = %w[FLAGD_TARGET_URI FLAGD_DEFAULT_AUTHORITY]
      original = keys.to_h { |key| [key, ENV[key]] }
      keys.each { |key| ENV[key] = nil }
      example.run
    ensure
      original.each { |key, value| ENV[key] = value }
    end

    it "defaults target_uri and default_authority to nil" do
      config = described_class.default_config

      expect(config.target_uri).to be_nil
      expect(config.default_authority).to be_nil
    end

    it "reads both options from their environment variables" do
      ENV["FLAGD_TARGET_URI"] = "envoy://mesh/flagd"
      ENV["FLAGD_DEFAULT_AUTHORITY"] = "flagd.internal:8013"

      config = described_class.environment_variables_config

      expect(config.target_uri).to eq("envoy://mesh/flagd")
      expect(config.default_authority).to eq("flagd.internal:8013")
    end
  end

  describe "#server_address" do
    it "uses target_uri before host and port" do
      config = configuration_class.new(host: "localhost", port: 8013, target_uri: "envoy://mesh/flagd")

      expect(client.send(:server_address, config)).to eq("envoy://mesh/flagd")
    end

    it "uses target_uri before a unix socket path" do
      config = configuration_class.new(unix_socket_path: "/tmp/flagd.sock", target_uri: "dns:///flagd:8013")

      expect(client.send(:server_address, config)).to eq("dns:///flagd:8013")
    end

    it "keeps unix socket and host/port behavior when target_uri is unset" do
      socket_config = configuration_class.new(unix_socket_path: "/tmp/flagd.sock")
      tcp_config = configuration_class.new(host: "flagd", port: 8014)

      expect(client.send(:server_address, socket_config)).to eq("unix:///tmp/flagd.sock")
      expect(client.send(:server_address, tcp_config)).to eq("flagd:8014")
    end
  end

  describe "#grpc_client" do
    it "passes default_authority as a gRPC channel argument" do
      config = configuration_class.new(
        host: "localhost",
        port: 8013,
        target_uri: "envoy://mesh/flagd",
        default_authority: "flagd.internal:8013"
      )
      stub = double(freeze: nil)

      expect(OpenFeature::Flagd::Provider::Grpc::Evaluation::V2::Service::Stub).to receive(:new).with(
        "envoy://mesh/flagd",
        :this_channel_is_insecure,
        channel_args: {"grpc.default_authority" => "flagd.internal:8013"}
      ).and_return(stub)

      client.send(:grpc_client, config)
    end

    it "does not add channel args when default_authority is unset" do
      config = configuration_class.new(host: "localhost", port: 8013)
      stub = double(freeze: nil)

      expect(OpenFeature::Flagd::Provider::Grpc::Evaluation::V2::Service::Stub).to receive(:new).with(
        "localhost:8013",
        :this_channel_is_insecure
      ).and_return(stub)

      client.send(:grpc_client, config)
    end
  end
end
