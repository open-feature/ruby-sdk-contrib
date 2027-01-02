# frozen_string_literal: true

require "uri"

module OpenFeature
  module TCK
    # A defect the provider is known to have. It says why a capability is not claimed, or why a basic scenario fails,
    # and never changes a result.
    #
    # It names either a capability, as in capabilities:, or a basic scenario by its name in the feature file. The issue
    # is the complete address where the defect is tracked, if it is.
    KnownDeviation = Data.define(:summary, :capability, :scenario, :issue) do
      def initialize(summary:, capability: nil, scenario: nil, issue: nil)
        raise ArgumentError, "a known deviation has to say what is wrong" if summary.to_s.strip.empty?
        raise ArgumentError, "a known deviation names a capability or a scenario" unless capability.nil? ^ scenario.nil?
        unless issue.nil? || address?(issue)
          raise ArgumentError, "the issue of a known deviation has to be a complete address, not #{issue.inspect}"
        end

        super
      end

      private

      def address?(issue)
        uri = URI.parse(issue.to_s)
        uri.is_a?(URI::HTTP) && !uri.host.to_s.empty?
      rescue URI::InvalidURIError
        false
      end
    end
  end
end
