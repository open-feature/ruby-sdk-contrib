# frozen_string_literal: true

# The provider conformance suite of the OpenFeature specification, against flagd's OFREP API.
# Run it with `bundle exec rake tck`; see ../../../tools/openfeature-tck/README.md.
# It does not load spec_helper: WebMock would block the requests to the backend.
require "open_feature/sdk"
require "openfeature/ofrep/provider"
require "openfeature/tck"

# The backend of the flagd provider's suite, which offers OFREP on port 8016.
backend = OpenFeature::TCK::ComposeControl.new(
  File.join(__dir__, "../../openfeature-flagd-provider/tck/docker-compose.yaml")
)

# Until https://github.com/open-feature/ruby-sdk-contrib/issues/395 is fixed (a fix is proposed in
# https://github.com/open-feature/ruby-sdk-contrib/pull/398), the provider asks the server nothing without a
# targeting key, and most scenarios set none. So the run fails, both in basic scenarios and in claimed
# capabilities. Only basic scenarios can be named here; once they pass, the run says to remove the entries.
no_targeting_key = [
  "Requesting the wrong type returns the code default",
  "An unknown flag key returns the code default",
  "Resolve values",
  "A falsy value is a value, not an absence",
  "A large integer resolves without loss of precision",
  "An integer flag resolves as an integer",
  "A float flag resolves as a float"
].map do |scenario|
  OpenFeature::TCK::KnownDeviation.new(
    scenario: scenario,
    summary: "an evaluation without a targeting key fails with INVALID_CONTEXT",
    issue: "https://github.com/open-feature/ruby-sdk-contrib/issues/395"
  )
end

# The claims are what the provider supports once #395 is fixed. Not claimed:
# - :disabled_flags: flagd answers a disabled flag without value and variant, which the provider reports as
#   PARSE_ERROR. Claim it once https://github.com/open-feature/ruby-sdk-contrib/pull/358 or another fix is merged.
# - :numeric_coercion: flagd sends a float such as 10.0 as 10, which the provider refuses as a float.
# - :lifecycle, :unavailable, :reinitialization: the provider has no init and no shutdown.
# - :events, :configuration_change, :stale: it emits no events.
OpenFeature::TCK.describe "ofrep",
  control: backend,
  new_provider: -> {
    configuration = OpenFeature::OFREP::Configuration.new(base_url: "http://#{backend.host}:#{backend.port(8016)}")
    OpenFeature::OFREP::Provider.new(configuration: configuration)
  },
  capabilities: %i[
    object
    variants
    targeting
    standard_reasons
    string_typing
    fully_typed_values
    large_integers
  ],
  known_deviations: no_targeting_key + [
    OpenFeature::TCK::KnownDeviation.new(
      capability: :disabled_flags,
      summary: "a response without value and variant is a PARSE_ERROR",
      issue: "https://github.com/open-feature/ruby-sdk-contrib/pull/358"
    )
  ]
