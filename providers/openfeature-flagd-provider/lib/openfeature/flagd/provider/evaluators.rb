# frozen_string_literal: true

require_relative "evaluators/starts_with"

module OpenFeature
  module Flagd
    module Provider
      module Evaluators
        # Evaluators module contains custom JSON Logic operators for in-process flagd evaluation.
        # These operators are used to evaluate targeting rules locally without network calls.
      end
    end
  end
end
