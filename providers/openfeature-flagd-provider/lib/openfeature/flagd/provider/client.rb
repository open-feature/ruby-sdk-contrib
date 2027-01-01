# frozen_string_literal: true

require "grpc"
require "google/protobuf/well_known_types"
require "open_feature/sdk"

require "flagd/evaluation/v2/evaluation_services_pb"
require_relative "configuration"

module OpenFeature
  module Flagd
    module Provider
      # Client represents a wrapper for the GRPC stub that allows for resolution of boolean, string, number, and object
      # values. The implementation follows the details specified in https://openfeature.dev/docs/specification/sections/providers
      #
      #
      # The Client provides the following methods and attributes:
      #
      # * <tt>metadata</tt> - Returns the associated provider metadata with the name
      #
      # * <tt>fetch_boolean_value(flag_key:, default_value:, evaluation_context: nil)</tt>
      #   manner; <tt>client.fetch_boolean(flag_key: 'boolean-flag', default_value: false)</tt>
      #
      # * <tt>fetch_integer_value(flag_key:, default_value:, evaluation_context: nil)</tt>
      #   manner; <tt>client.fetch_integer_value(flag_key: 'integer-flag', default_value: 2)</tt>
      #
      # * <tt>fetch_float_value(flag_key:, default_value:, evaluation_context: nil)</tt>
      #   manner; <tt>client.fetch_float_value(flag_key: 'float-flag', default_value: 2.0)</tt>
      #
      # * <tt>fetch_string_value(flag_key:, default_value:, evaluation_context: nil)</tt>
      #   manner; <tt>client.fetch_string_value(flag_key: 'string-flag', default_value: 'some-default-value')</tt>
      #
      # * <tt>fetch_object_value(flag_key:, default_value:, evaluation_context: nil)</tt>
      #   manner; <tt>client.fetch_object_value(flag_key: 'flag', default_value: { default_value: 'value'})</tt>
      class Client
        PROVIDER_NAME = "flagd Provider"

        GRPC_ERROR_CODES = {
          GRPC::Core::StatusCodes::NOT_FOUND => OpenFeature::SDK::Provider::ErrorCode::FLAG_NOT_FOUND,
          GRPC::Core::StatusCodes::INVALID_ARGUMENT => OpenFeature::SDK::Provider::ErrorCode::TYPE_MISMATCH,
          GRPC::Core::StatusCodes::DATA_LOSS => OpenFeature::SDK::Provider::ErrorCode::PARSE_ERROR
        }.freeze

        attr_reader :metadata

        def initialize(configuration: nil)
          configuration ||= Configuration.default_config
          @metadata = OpenFeature::SDK::Provider::ProviderMetadata.new(name: PROVIDER_NAME).freeze
          @deadline_ms = configuration.deadline_ms
          @grpc_client = grpc_client(configuration)
        end

        def fetch_boolean_value(flag_key:, default_value:, evaluation_context: nil)
          request = Grpc::Evaluation::V2::ResolveBooleanRequest.new(flag_key: flag_key, context: prepare_evaluation_context(evaluation_context))
          process_request(default_value) { @grpc_client.resolve_boolean(request, deadline: deadline) }
        end

        def fetch_number_value(flag_key:, default_value:, evaluation_context: nil)
          raise "fetch_number_value is not supported by flagd"
        end

        def fetch_integer_value(flag_key:, default_value:, evaluation_context: nil)
          request = Grpc::Evaluation::V2::ResolveIntRequest.new(flag_key: flag_key, context: prepare_evaluation_context(evaluation_context))
          process_request(default_value) { @grpc_client.resolve_int(request, deadline: deadline) }
        end

        def fetch_float_value(flag_key:, default_value:, evaluation_context: nil)
          request = Grpc::Evaluation::V2::ResolveFloatRequest.new(flag_key: flag_key, context: prepare_evaluation_context(evaluation_context))
          process_request(default_value) { @grpc_client.resolve_float(request, deadline: deadline) }
        end

        def fetch_string_value(flag_key:, default_value:, evaluation_context: nil)
          request = Grpc::Evaluation::V2::ResolveStringRequest.new(flag_key: flag_key, context: prepare_evaluation_context(evaluation_context))
          process_request(default_value) { @grpc_client.resolve_string(request, deadline: deadline) }
        end

        def fetch_object_value(flag_key:, default_value:, evaluation_context: nil)
          request = Grpc::Evaluation::V2::ResolveObjectRequest.new(flag_key: flag_key, context: prepare_evaluation_context(evaluation_context))
          process_request(default_value) { @grpc_client.resolve_object(request, deadline: deadline) }
        end

        private

        def process_request(default_value, &block)
          response = block.call
          # no value means use the code default; reasons only affect telemetry
          value = response.has_value? ? response.value : default_value
          # SDK >= 0.8 rejects non-Hash object values, so unwrap protobuf Structs
          value = value.to_h if value.is_a?(Google::Protobuf::Struct)
          OpenFeature::SDK::Provider::ResolutionDetails.new(
            value: value,
            reason: response.reason,
            variant: response.variant.to_s.empty? ? nil : response.variant,
            error_code: nil,
            error_message: nil,
            # flagd sends flag metadata as a protobuf Struct; an absent field means no metadata
            flag_metadata: response.metadata&.to_h || {}
          )
        rescue GRPC::BadStatus => e
          error_code = GRPC_ERROR_CODES.fetch(e.code, OpenFeature::SDK::Provider::ErrorCode::GENERAL)
          error_response(default_value, error_code, e.message)
        rescue => e
          error_response(default_value, OpenFeature::SDK::Provider::ErrorCode::GENERAL, e.message)
        end

        def prepare_evaluation_context(evaluation_context)
          return nil unless evaluation_context

          fields = evaluation_context.fields.each_with_object({}) do |(key, value), copy|
            copy[key.to_s] = normalize_context_value(value)
          end
          targeting_key = fields.delete("targeting_key")
          if targeting_key.nil? && evaluation_context.respond_to?(:targeting_key)
            targeting_key = normalize_context_value(evaluation_context.targeting_key)
          end
          fields["targetingKey"] = targeting_key unless targeting_key.nil?
          Google::Protobuf::Struct.from_hash(fields)
        end

        def normalize_context_value(value)
          case value
          when NilClass, TrueClass, FalseClass, String, Integer, Float
            value
          when Numeric
            value.to_f
          when Symbol
            value.to_s
          when Hash
            value.each_with_object({}) do |(key, nested_value), copy|
              copy[key.to_s] = normalize_context_value(nested_value)
            end
          when Array, Set
            value.map { |item| normalize_context_value(item) }
          else
            value
          end
        end

        def error_response(default_value, error_code, error_message)
          OpenFeature::SDK::Provider::ResolutionDetails.new(
            value: default_value,
            reason: OpenFeature::SDK::Provider::Reason::ERROR,
            variant: nil,
            error_code: error_code,
            error_message: error_message,
            flag_metadata: {}
          )
        end

        def deadline
          return nil if @deadline_ms.nil?

          GRPC::Core::TimeConsts.from_relative_time(@deadline_ms / 1000.0)
        end

        def grpc_client(configuration)
          options = :this_channel_is_insecure
          if configuration.tls
            options = GRPC::Core::ChannelCredentials.new(
              configuration.root_cert
            )
          end

          Grpc::Evaluation::V2::Service::Stub.new(
            server_address(configuration),
            options,
            channel_args: channel_args(configuration)
          ).freeze
        end

        # A keep_alive_time_ms of 0 (the default) leaves keepalive pings disabled
        def channel_args(configuration)
          keep_alive_time_ms = configuration.keep_alive_time_ms.to_i
          return {} unless keep_alive_time_ms.positive?

          {"grpc.keepalive_time_ms" => keep_alive_time_ms}
        end

        def server_address(configuration)
          if configuration.unix_socket_path
            "unix://#{configuration.unix_socket_path}"
          else
            "#{configuration.host}:#{configuration.port}"
          end
        end
      end
    end
  end
end
