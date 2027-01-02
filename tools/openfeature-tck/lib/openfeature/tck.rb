# frozen_string_literal: true

require "json"
require "open_feature/sdk"
require "open_feature/sdk/isolated"

require_relative "tck/version"
require_relative "tck/assets"
require_relative "tck/capability"
require_relative "tck/config"
require_relative "tck/known_deviation"
require_relative "tck/scenario"
require_relative "tck/preflight"
require_relative "tck/control"
require_relative "tck/compose_control"
require_relative "tck/scenario_run"
require_relative "tck/verdict"
require_relative "tck/run"
require_relative "tck/result_file"
require_relative "tck/conformance_report"
require_relative "tck/rspec"

module OpenFeature
  # The provider conformance suite of Appendix F of the OpenFeature specification.
  module TCK
    # The suite could not run as asked, or a scenario failed.
    Error = Class.new(StandardError)

    # The flag set a backend under test has to serve, parsed from flagd's format.
    def self.canonical_flags
      JSON.parse(Assets.files.fetch("flags/canonical-flags.json"))
    end
  end
end
