# frozen_string_literal: true

require_relative "lib/openfeature/tck/version"

Gem::Specification.new do |spec|
  spec.name = "openfeature-tck"
  spec.version = OpenFeature::TCK::VERSION
  spec.authors = ["OpenFeature Contributors"]
  spec.email = ["cncf-openfeature-contributors@lists.cncf.io"]

  spec.summary = "Conformance suite for OpenFeature Ruby providers"
  spec.description = "The provider conformance suite (TCK) of Appendix F of the OpenFeature specification, run with RSpec"
  spec.homepage = "https://github.com/open-feature/ruby-sdk-contrib/tree/main/tools/openfeature-tck"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["bug_tracker_uri"] = "https://github.com/open-feature/ruby-sdk-contrib/issues"
  spec.metadata["documentation_uri"] = "#{spec.homepage}/README.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  # The scenarios, flag set and control API, listed by name so that a build without the submodule fails.
  assets = %w[
    flags/canonical-flags.json
    gherkin/errors.feature
    gherkin/evaluation.feature
    gherkin/events.feature
    gherkin/lifecycle.feature
    gherkin/metadata.feature
    gherkin/reason.feature
    openapi/control-api.yaml
  ].map { |file| "open-feature-spec/specification/assets/provider-tck/#{file}" }

  spec.files = Dir.chdir(__dir__) { Dir["lib/**/*.rb"] } + ["README.md"] + assets
  spec.require_paths = ["lib"]

  spec.add_runtime_dependency "cucumber-gherkin", ">= 27", "< 44"
  spec.add_runtime_dependency "openfeature-sdk", "~> 0.8"
  spec.add_runtime_dependency "rspec-core", "~> 3.13"

  spec.add_development_dependency "json_schemer", "~> 2.5"
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.13.0"
  spec.add_development_dependency "standard", ">= 1.35.1"
  spec.add_development_dependency "rubocop"
  spec.add_development_dependency "standard-performance"
end
