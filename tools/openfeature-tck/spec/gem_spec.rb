# frozen_string_literal: true

require "spec_helper"
require "open3"
require "rubygems/package"

RSpec.describe "The gem" do
  let(:root) { File.expand_path("..", __dir__) }

  def copy_of_the_gem(directory, entries)
    entries.each { |entry| FileUtils.cp_r("#{root}/#{entry}", directory) }
  end

  def gem_build(directory)
    Open3.capture2e(RbConfig.ruby, "-S", "gem", "build", "openfeature-tck.gemspec", "--output", "built.gem", chdir: directory)
  end

  it "brings the files of the specification, so that it runs without the submodule" do
    Dir.mktmpdir do |dir|
      copy_of_the_gem(dir, %w[lib open-feature-spec openfeature-tck.gemspec README.md])
      output, status = gem_build(dir)
      expect(status).to be_success, output
      Gem::Package.new("#{dir}/built.gem").extract_files("#{dir}/unpacked")

      script = 'require "openfeature/tck"; puts $LOADED_FEATURES.grep(/tck\/assets/), OpenFeature::TCK.canonical_flags.size'
      output, status = Open3.capture2e(RbConfig.ruby, "-I", "#{dir}/unpacked/lib", "-e", script)

      expect(status).to be_success, output
      expect(output).to include("#{dir}/unpacked/lib/openfeature/tck/assets.rb")
    end
  end

  it "cannot be built without the submodule" do
    Dir.mktmpdir do |dir|
      copy_of_the_gem(dir, %w[lib openfeature-tck.gemspec README.md])

      output, status = gem_build(dir)

      expect(status).not_to be_success
      expect(output).to include("canonical-flags.json")
    end
  end
end
