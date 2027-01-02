# frozen_string_literal: true

module OpenFeature
  module TCK
    # The optional parts of the provider contract, each with the tag of its scenarios.
    CAPABILITIES = {
      events: "@events",
      lifecycle: "@lifecycle",
      reinitialization: "@reinitialization",
      stale: "@stale",
      unavailable: "@unavailable",
      configuration_change: "@configuration-change",
      object: "@object",
      variants: "@variants",
      disabled_flags: "@disabled-flags",
      targeting: "@targeting",
      standard_reasons: "@standard-reasons",
      string_typing: "@string-typing",
      fully_typed_values: "@fully-typed-values",
      numeric_coercion: "@numeric-coercion",
      large_integers: "@large-integers"
    }.freeze

    # Named by the specification, but no scenario can test them yet.
    RESERVED = {caching: "@caching"}.freeze

    private_constant :CAPABILITIES, :RESERVED
  end
end
