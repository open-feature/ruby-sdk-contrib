# frozen_string_literal: true

require "digest"

module OpenFeature
  module TCK
    # The scenarios, flag set and control API of open-feature/spec.
    module Assets
      ROOT = File.expand_path("../../../open-feature-spec/specification/assets/provider-tck", __dir__)
      # Over the path, size and content of each file; the same value as in the Go and .NET suites.
      DIGEST = "47bd565367f60d1df83c211aa799d54c1955e17232423aee7f304004ea8df681"
      # The commit of open-feature/spec these files come from. It changes together with the digest.
      REVISION = "10b1a610ed0afe6bf0e38b441d7362f5a76cb47d"

      # The content of each file by its path, only if these are the files this version was written for.
      def self.files(root = ROOT)
        files = Dir.glob("{flags,gherkin,openapi}/**/*", base: root)
          .select { |path| File.file?(File.join(root, path)) }
          .to_h { |path| [path, File.read(File.join(root, path), encoding: "UTF-8").gsub("\r\n", "\n")] }
        found = digest(files)
        return files if found == DIGEST

        raise Error, "#{root} does not hold the files of the specification this suite was written for, " \
          "their digest is #{found}. In a checkout of the repository, run: git submodule update --init"
      end

      def self.digest(files)
        Digest::SHA256.hexdigest(files.sort.map { |path, content| "#{path}\n#{content.bytesize}\n#{content}" }.join)
      end
    end
    private_constant :Assets
  end
end
