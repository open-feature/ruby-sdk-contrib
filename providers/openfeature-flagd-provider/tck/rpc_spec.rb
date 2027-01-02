# frozen_string_literal: true

# The provider conformance suite of the OpenFeature specification, against the RPC resolver.
# Run it with `bundle exec rake tck`; see ../../../tools/openfeature-tck/README.md.
require "openfeature/flagd/provider"
require "openfeature/tck"

backend = OpenFeature::TCK::ComposeControl.new(File.join(__dir__, "docker-compose.yaml"))

# Not claimed, all because the provider has no init and no shutdown and emits no events yet,
# https://github.com/open-feature/ruby-sdk-contrib/issues/367:
# - :lifecycle: there is no init that reaches flagd and no shutdown to call.
# - :unavailable: without init, nothing reports that flagd cannot be reached.
# - :reinitialization: needs :lifecycle.
# - :events, :configuration_change: no event stream is opened, so a changed flag is not announced.
# - :stale: the loss of the connection is not noticed.
OpenFeature::TCK.describe "flagd-rpc",
  control: backend,
  new_provider: -> {
    OpenFeature::Flagd::Provider.build_client.tap do |provider|
      provider.configure(host: backend.host, port: backend.port(8013), tls: false)
    end
  },
  capabilities: %i[
    object
    variants
    disabled_flags
    targeting
    standard_reasons
    string_typing
    fully_typed_values
    numeric_coercion
    large_integers
  ]
