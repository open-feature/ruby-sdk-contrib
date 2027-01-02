# frozen_string_literal: true

require "open3"

# Runs a suite in a process of its own, as exit codes and what RSpec does after a run can only be seen from outside.
module ChildProcess
  SUITE = <<~RUBY
    require "openfeature/tck"

    control = OpenFeature::TCK::InMemoryControl.new
    OpenFeature::TCK.describe "child", control:, new_provider: control.method(:new_provider), capabilities: %i[object]
  RUBY

  # One basic scenario fails: the provider has no name.
  FAILING_SUITE = SUITE.sub("new_provider: control.method(:new_provider)",
    'new_provider: -> { control.new_provider.tap { |p| def p.metadata = Struct.new(:name).new("") } }')

  ENVIRONMENT = {"SPEC_OPTS" => nil, "OPENFEATURE_TCK_RESULTS" => nil, "TCK_REPORT_DIR" => nil}.freeze

  def in_directory(files)
    Dir.mktmpdir do |dir|
      files.each { |name, content| File.write("#{dir}/#{name}", content) }
      yield dir
    end
  end

  # Output and status of rspec on a file with this code, which writes its reports to a directory if one is given.
  def rspec(*arguments, code: SUITE, reports: nil)
    in_directory("suite.rb" => code) do |dir|
      Open3.capture2e({**ENVIRONMENT, "TCK_REPORT_DIR" => reports}, RbConfig.ruby, Gem.bin_path("rspec-core", "rspec"),
        "--options", File::NULL, *arguments, "#{dir}/suite.rb")
    end
  end

  def ruby(code)
    in_directory("suite.rb" => code) { |dir| Open3.capture2e(ENVIRONMENT, RbConfig.ruby, "#{dir}/suite.rb") }
  end
end
