# frozen_string_literal: true

# The conformance suite for the in-memory provider of the SDK, and the example for a provider without a backend.
require "openfeature/tck"

control = OpenFeature::TCK::InMemoryControl.new

# Not claimed: the provider has no initialization and no connection, and it refuses 10.0 as an integer.
OpenFeature::TCK.describe "in-memory",
  control:,
  new_provider: control.method(:new_provider),
  capabilities: %i[
    events configuration_change object variants disabled_flags targeting
    standard_reasons string_typing fully_typed_values large_integers
  ]
