# frozen_string_literal: true

module OpenFeature
  module TCK
    # What one suite was described with.
    Config = Data.define(:name, :control, :new_provider, :new_unavailable_provider, :capabilities,
      :known_deviations, :event_timeout, :ready_timeout, :startup_timeout) do
      def claims?(capability) = capabilities.include?(capability)

      def claimed_tags = CAPABILITIES.values_at(*capabilities)
    end
    private_constant :Config
  end
end
