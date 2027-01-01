# frozen_string_literal: true

require "opentelemetry"
require "open_feature/sdk"

module OpenFeature
  module OTel
    module Hook
      class TracesHook
        def initialize(record_exceptions: true)
          @record_exceptions = record_exceptions
        end

        def finally(hook_context:, evaluation_details:, hints:)
          span = ::OpenTelemetry::Trace.current_span
          return unless span.recording?

          event = ::OpenFeature::SDK::Telemetry.create_evaluation_event(
            hook_context: hook_context,
            evaluation_details: evaluation_details
          )

          span.add_event(event.name, attributes: event.attributes)
        rescue # rubocop:disable Lint/SuppressedException
        end

        def error(hook_context:, exception:, hints:)
          return unless @record_exceptions

          span = ::OpenTelemetry::Trace.current_span
          return unless span.recording?

          span.record_exception(exception)
        rescue # rubocop:disable Lint/SuppressedException
        end
      end
    end
  end
end
