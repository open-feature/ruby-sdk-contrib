# frozen_string_literal: true

module OpenFeature
  module Flagd
    module Provider
      module Evaluators
        # StartsWith implements the flagd `starts_with` custom JSON Logic operator.
        #
        # This operator checks if a string starts with a given prefix.
        # It follows the specification at:
        # https://flagd.dev/reference/specifications/custom-operations/string-comparison-operation-spec/
        #
        # Behavior:
        # - Returns true when the first string starts with the prefix
        # - Returns false when it does not
        # - Returns nil when the argument count is not exactly two
        # - Returns nil when either argument is not a String
        # - Does not coerce numbers, booleans, arrays, or nil into strings
        # - Preserves case sensitivity
        # - Supports UTF-8 strings
        #
        # Example JSON Logic:
        #   {"starts_with": [{"var": "locale"}, "en"]}
        #
        # The JSON Logic engine resolves the `var` expression before applying this operator,
        # so this implementation receives the resolved values directly.
        module StartsWith
          class << self
            # Evaluate the starts_with operator.
            #
            # @param args [Array] An array containing exactly two elements: [string, prefix]
            # @return [Boolean, nil] true if string starts with prefix, false otherwise, or nil for invalid inputs
            def evaluate(args)
              # Return nil if argument count is not exactly two
              return nil unless args.is_a?(Array) && args.size == 2

              string, prefix = args

              # Return nil if either argument is not a String
              return nil unless string.is_a?(String) && prefix.is_a?(String)

              # Use Ruby's built-in start_with? for the check
              string.start_with?(prefix)
            end
          end
        end
      end
    end
  end
end
