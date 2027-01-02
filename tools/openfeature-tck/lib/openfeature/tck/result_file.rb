# frozen_string_literal: true

module OpenFeature
  module TCK
    # How the Rake task learns, from outside the test process, what each suite came to.
    module ResultFile
      VARIABLE = "OPENFEATURE_TCK_RESULTS"

      def self.append(result, name)
        path = ENV[VARIABLE]
        File.write(path, "#{result}\t#{name}\n", mode: "a") if path
      end

      def self.count(path) = File.readlines(path).size

      # One line, and a passing one: with more suites in a file, one that was skipped would go unnoticed.
      def self.passed?(path)
        count(path) == 1 && File.read(path).start_with?("PASSED\t")
      end
    end
    private_constant :ResultFile
  end
end
