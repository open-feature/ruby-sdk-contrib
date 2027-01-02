# frozen_string_literal: true

require "rake"
require "rake/tasklib"
require "rbconfig"
require "tempfile"

require_relative "result_file"

module OpenFeature
  module TCK
    # A Rake task that runs each spec file with RSpec, and fails unless each one wrote one passing result: a file
    # holds one suite. Only a check from outside sees a file that never reaches OpenFeature::TCK.describe.
    #
    #   OpenFeature::TCK::RakeTask.new(:tck, "tck/rpc_spec.rb")
    class RakeTask < ::Rake::TaskLib
      def initialize(name = :tck, *files)
        super()
        raise ArgumentError, "name the spec files of the suite" if files.empty?

        desc "Run the OpenFeature provider conformance suite"
        task(name) do
          failed = files.reject { |file| passed?(file) }
          abort "tck: did not pass: #{failed.join(", ")}" if failed.any?
        end
      end

      private

      def passed?(file)
        Tempfile.create("openfeature-tck") do |results|
          succeeded = system({ResultFile::VARIABLE => results.path}, RbConfig.ruby, Gem.bin_path("rspec-core", "rspec"), file)
          count = ResultFile.count(results.path)
          warn "tck: #{file} wrote no result" if count.zero?
          warn "tck: #{file} wrote #{count} results, and a file holds one suite" if count > 1
          succeeded && ResultFile.passed?(results.path)
        end
      end
    end
  end
end
