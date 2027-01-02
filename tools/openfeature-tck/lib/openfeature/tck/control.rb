# frozen_string_literal: true

module OpenFeature
  module TCK
    # Changes the SDK's in-memory provider. It is the example for a provider without a backend; a provider that has
    # one must not be changed from inside the process.
    class InMemoryControl
      # The one targeting rule of the flag set: this key resolves "hit", any other the default variant.
      TARGETING_KEY = "5c3d8535-f81a-4478-a6d3-afaa4d51199e"
      private_constant :TARGETING_KEY

      def backend_type = :in_process

      # A new provider for the next scenario, with the canonical flag set.
      def new_provider
        @provider = OpenFeature::SDK::Provider::InMemoryProvider.new(flags)
      end

      # Nothing to do: every scenario gets a new provider.
      def prepare_scenario
      end

      def change_flag
        flag = flags.fetch("changing-flag")
        flag.default_variant = (flag.variants.keys - [flag.default_variant]).first
        @provider.add_flag(flag_key: "changing-flag", value: flag)
      end

      private

      def flags
        TCK.canonical_flags.fetch("flags").transform_values do |flag|
          OpenFeature::SDK::Provider::InMemoryProvider::Flag.new(
            variants: flag.fetch("variants"),
            default_variant: flag.fetch("defaultVariant"),
            disabled: flag.fetch("state") == "DISABLED",
            context_evaluator: flag["targeting"] && ->(context) { "hit" if context&.targeting_key == TARGETING_KEY }
          )
        end
      end
    end
  end
end
