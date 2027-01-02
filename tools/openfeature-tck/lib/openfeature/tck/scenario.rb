# frozen_string_literal: true

require "gherkin"

module OpenFeature
  module TCK
    # One scenario, or one row of a scenario outline, and what became of it.
    class Scenario
      Step = Data.define(:text, :table)

      attr_reader :path, :line, :name, :tags, :steps, :status, :reason

      # Background steps and the tags of feature, scenario and examples are already applied.
      def self.compile(files)
        files.keys.grep(/\.feature\z/).sort.flat_map { |path| parse(path, files.fetch(path)) }
      end

      def self.parse(path, source)
        messages = ::Gherkin.from_source(path, source, {include_gherkin_document: true, include_pickles: true}).to_a
        error = messages.filter_map(&:parse_error).first
        raise Error, "#{path} does not parse: #{error.message}" if error

        lines = lines_by_id(messages.filter_map(&:gherkin_document).first.feature.children)
        messages.filter_map(&:pickle).map do |pickle|
          steps = pickle.steps.map { |step| Step.new(text: step.text, table: table(step)) }
          new(path:, line: lines.fetch(pickle.ast_node_ids.last), name: pickle.name, tags: pickle.tags.map(&:name).uniq, steps:)
        end
      end

      def self.lines_by_id(children)
        children.each_with_object({}) do |child, lines|
          lines.merge!(lines_by_id(child.rule.children)) if child.respond_to?(:rule) && child.rule
          next unless child.scenario

          rows = child.scenario.examples.flat_map(&:table_body)
          [child.scenario, *rows].each { |node| lines[node.id] = node.location.line }
        end
      end

      def self.table(step)
        step.argument&.data_table&.rows&.map { |row| row.cells.map(&:value) }
      end

      private_class_method :parse, :lines_by_id, :table

      def initialize(path:, line:, name:, tags:, steps:)
        @path = path
        @line = line
        @name = name
        @tags = tags
        @steps = steps
        @status = :did_not_run
      end

      def id = "#{path}:#{line} #{name}"

      # A scenario without a capability tag. It always runs and is never excused.
      def basic? = tags.empty?

      def skip(reason) = settle(:skipped, reason)

      def pass = settle(:passed, nil)

      def fail(reason) = settle(:failed, reason)

      private

      def settle(status, reason)
        @status = status
        @reason = reason
      end
    end
    private_constant :Scenario
  end
end
