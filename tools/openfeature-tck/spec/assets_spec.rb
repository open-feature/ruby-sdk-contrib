# frozen_string_literal: true

require "spec_helper"

module OpenFeature
  module TCK
    RSpec.describe "Assets" do
      def with_copy
        Dir.mktmpdir do |dir|
          FileUtils.cp_r("#{Assets::ROOT}/.", dir)
          yield dir
        end
      end

      it "are the eight files of the pin" do
        expect(Assets.files.keys).to contain_exactly(
          "flags/canonical-flags.json",
          "gherkin/errors.feature", "gherkin/evaluation.feature", "gherkin/events.feature",
          "gherkin/lifecycle.feature", "gherkin/metadata.feature", "gherkin/reason.feature",
          "openapi/control-api.yaml"
        )
      end

      it "are refused when one of them changed" do
        with_copy do |dir|
          File.write("#{dir}/gherkin/errors.feature", "\n", mode: "a")

          expect { Assets.files(dir) }.to raise_error(Error, /does not hold the files .* digest is \h{64}/)
        end
      end

      it "are refused when the submodule is not checked out" do
        Dir.mktmpdir do |dir|
          expect { Assets.files(dir) }.to raise_error(Error, /git submodule update --init/)
        end
      end

      it "are the same with the line endings of Windows" do
        with_copy do |dir|
          file = "#{dir}/gherkin/errors.feature"
          File.binwrite(file, File.binread(file).gsub("\n", "\r\n"))

          expect(Assets.files(dir)).to eq(Assets.files)
        end
      end

      it "give the canonical flag set" do
        expect(TCK.canonical_flags.fetch("flags")).to include("boolean-flag", "changing-flag")
      end

      it "follow a tag of the assets, which Renovate reads from the branch line" do
        expect(File.read(File.expand_path("../../../.gitmodules", __dir__))).to match(
          %r{\[submodule "tools/openfeature-tck/open-feature-spec"\][^\[]*branch = specification/assets/provider-tck/v\d}
        )
      end
    end
  end
end
