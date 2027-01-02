# frozen_string_literal: true

require_relative "lib/openfeature/ofrep/provider/version"

Gem::Specification.new do |spec|
  spec.name = "openfeature-ofrep-provider"
  spec.version = OpenFeature::OFREP::VERSION
  spec.authors = ["OpenFeature Contributors"]
  spec.email = ["cncf-openfeature-contributors@lists.cncf.io"]

  spec.summary = "The OFREP provider for the OpenFeature Ruby SDK"
  spec.description = "A vendor-neutral OFREP (OpenFeature Remote Evaluation Protocol) provider for the OpenFeature Ruby SDK"
  spec.homepage = "https://github.com/open-feature/ruby-sdk-contrib/tree/main/providers/openfeature-ofrep-provider"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/open-feature/ruby-sdk-contrib/tree/main/providers/openfeature-ofrep-provider"
  spec.metadata["changelog_uri"] = "https://github.com/open-feature/ruby-sdk-contrib/blob/main/providers/openfeature-ofrep-provider/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "https://github.com/open-feature/ruby-sdk-contrib/issues"
  spec.metadata["documentation_uri"] = "https://github.com/open-feature/ruby-sdk-contrib/tree/main/providers/openfeature-ofrep-provider/README.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    `git ls-files -z`.split("\x0").reject { |f| f.match(%r{^(test|spec|features|tck)/}) }
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{^exe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_runtime_dependency "openfeature-sdk", "~> 0.8.0"
  spec.add_runtime_dependency "faraday-net_http_persistent", "~> 2.3"

  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.13.0"
  spec.add_development_dependency "standard", ">= 1.35.1"
  spec.add_development_dependency "rubocop"
  spec.add_development_dependency "standard-performance"
  spec.add_development_dependency "simplecov", "~> 0.22"
  spec.add_development_dependency "webmock"
end
