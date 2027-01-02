# frozen_string_literal: true

require_relative "lib/openfeature/flagd/provider/version"

Gem::Specification.new do |spec|
  spec.name = "openfeature-flagd-provider"
  spec.version = OpenFeature::Flagd::VERSION
  spec.authors = ["OpenFeature Authors"]
  spec.email = ["cncf-openfeature-contributors@lists.cncf.io"]

  spec.summary = "The flagd provider for the OpenFeature Ruby SDK"
  spec.description = "The flagd provider for the OpenFeature Ruby SDK"
  spec.homepage = "https://github.com/open-feature/ruby-sdk-contrib/tree/main/providers/openfeature-flagd-provider"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/open-feature/ruby-sdk-contrib/tree/main/providers/openfeature-flagd-provider"
  spec.metadata["changelog_uri"] = "https://github.com/open-feature/ruby-sdk-contrib/blob/main/providers/openfeature-flagd-provider/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "https://github.com/open-feature/ruby-sdk-contrib/issues"
  spec.metadata["documentation_uri"] = "https://github.com/open-feature/ruby-sdk-contrib/tree/main/providers/openfeature-flagd-provider/README.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  # Generated gRPC bindings are not committed, so include them explicitly (see Rakefile :generate).
  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    tracked = `git ls-files -z`.split("\x0").reject { |f| f.match(%r{^(test|spec|features|tck)/}) }
    generated = Dir["lib/flagd/**/*.rb"]
    (tracked + generated).uniq
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{^exe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_runtime_dependency "grpc", "~> 1.50"
  spec.add_runtime_dependency "openfeature-sdk", "~> 0.8.0"

  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "grpc-tools", "~> 1.71"
  spec.add_development_dependency "rspec", "~> 3.13.0"
  spec.add_development_dependency "cucumber", "~> 9.2"
  spec.add_development_dependency "testcontainers-core", "~> 0.2"
  spec.add_development_dependency "base64"
  spec.add_development_dependency "logger"
  spec.add_development_dependency "standard"
  spec.add_development_dependency "rubocop"
  spec.add_development_dependency "simplecov", "~> 0.22"
end
