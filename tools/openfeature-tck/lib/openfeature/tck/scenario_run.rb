# frozen_string_literal: true

module OpenFeature
  module TCK
    # Runs the steps of one scenario and holds what they share. Each scenario has an SDK instance of its own.
    class ScenarioRun
      SDK = OpenFeature::SDK
      EVENTS = {
        "ready" => SDK::ProviderEvent::PROVIDER_READY,
        "stale" => SDK::ProviderEvent::PROVIDER_STALE,
        "error" => SDK::ProviderEvent::PROVIDER_ERROR,
        "change" => SDK::ProviderEvent::PROVIDER_CONFIGURATION_CHANGED
      }.freeze
      STEPS = {}
      private_constant :SDK, :EVENTS, :STEPS

      def self.step(pattern, &definition)
        STEPS[/\A(?:#{pattern.source})\z/] = definition
      end
      private_class_method :step

      def initialize(config, scenario)
        @config = config
        @scenario = scenario
        @api = SDK::Isolated.create_api
        @handlers = {}
        @received = {}
        @thrown = []
      end

      def call
        within("preparing the backend") { @config.control.prepare_scenario }
        @scenario.steps.each { |step| perform(step) }
      end

      # Through the SDK, which shuts the provider down and waits for it.
      def shutdown
        within("shutting the provider down after the scenario") { @api.shutdown }
      end

      # The provider

      step(/an? stable provider/) do
        create_provider(@config.new_provider)
        ready = Thread::Queue.new
        @client.add_handler(EVENTS.fetch("ready")) { |event| ready << event }
        within("initializing the provider") { @api.set_provider_and_wait(@provider, domain: @config.name) }
        # A provider that emits from a thread of its own may be ready only after set_provider_and_wait returned.
        check(ready.pop(timeout: @config.ready_timeout)) do
          "no ready event within #{@config.ready_timeout} s, the provider is #{@client.provider_status}"
        end
        check(@client.provider_status == "READY") { "the provider is #{@client.provider_status}" }
      end

      step(/an? unavailable provider/) do
        create_provider(@config.new_unavailable_provider)
        within("registering the provider") { @api.set_provider(@provider, domain: @config.name) }
      end

      # Shutting down and initializing again call the provider itself: the SDK would do each only once.
      step(/the provider is shut down/) do
        started = now
        returned = call_provider("the shutdown") { @provider.shutdown }
        @shutdown_seconds = (now - started if returned)
      end

      step(/the provider is initialized again/) do
        call_provider("the initialization") { initialize_provider }
      end

      step(/the shutdown should have completed within (\d+)ms/) do |limit|
        check(@shutdown_seconds) { @thrown.last || "the provider was not shut down" }
        check(@shutdown_seconds * 1000 <= Integer(limit)) { "the shutdown took #{(@shutdown_seconds * 1000).round} ms" }
      end

      step(/the provider metadata name should not be empty/) do
        name = @provider.metadata&.name.to_s
        check(!name.strip.empty?) { "the name is empty" }
        @scenario.provider_name = name
      end

      # The flag

      step(/an? (Boolean|String|Integer|Float|Object)-flag with key "([^"]*)" and a default value "([^"]*)"/) do |type, key, default|
        @type = type.downcase
        @key = key
        @default = parse(type, default)
      end

      step(/a context containing a targeting key with value "([^"]*)"/) do |targeting_key|
        @context = SDK::EvaluationContext.new(targeting_key:)
      end

      step(/the flag was evaluated with details/) do
        @details = nil
        call_provider("the evaluation") do
          @details = @client.public_send(:"fetch_#{@type}_details", flag_key: @key, default_value: @default, evaluation_context: @context)
        end
      end

      step(/the resolved details value should be "([^"]*)"/) do |value|
        expect_detail("the value", parse(@type.capitalize, value), details.value)
      end

      step(/the resolved object value should contain/) do |table|
        value = details.value
        check(value.is_a?(Hash)) { "the value is no object but #{show(value)}" }
        members = value.transform_keys(&:to_s)
        # Members are compared by value, as a backend may not tell 100 from 100.0 inside an object.
        table.drop(1).each do |key, type, text|
          expected = parse(type, text)
          check(members[key] == expected) { "#{key.inspect} should be #{show(expected)}, but is #{show(members[key])}" }
        end
      end

      step(/the resolved value is remembered/) { @remembered = [details.value] }

      step(/the resolved details value should have changed/) do
        check(@remembered) { "no value was remembered" }
        check(@remembered != [details.value]) { "the value is still #{show(details.value)}" }
      end

      step(/the variant should be "([^"]*)"/) { |variant| expect_detail("the variant", variant, details.variant) }

      step(/the reason should be "([^"]*)"/) { |reason| expect_detail("the reason", reason, details.reason) }

      step(/the error-code should be "([^"]*)"/) { |code| expect_detail("the error code", code, details.error_code.to_s) }

      step(/the error message should be empty/) { expect_detail("the error message", "", details.error_message.to_s) }

      step(/no exception should have been thrown/) do
        check(@called) { "the scenario did not call the provider" }
        check(@thrown.empty?) { @thrown.join("; ") }
      end

      # Events and the backend

      step(/an? (ready|stale|error|change) event handler/) do |kind|
        next if @handlers.key?(kind)

        queue = @handlers[kind] = Thread::Queue.new
        @client.add_handler(EVENTS.fetch(kind)) { |event| queue << event }
      end

      step(/an? (ready|stale|error|change) event was fired/) { |kind| await(kind, @config.event_timeout) }

      step(/the (ready|stale|error|change) event handler should have been executed/) { |kind| await(kind, @config.event_timeout) }

      step(/the (ready|stale|error|change) event handler should have been executed within (\d+)ms/) do |kind, limit|
        await(kind, Integer(limit) / 1000.0)
      end

      step(/the flag should be part of the event payload/) do
        changed = Array(@received.dig("change", :flags_changed)).map(&:to_s)
        check(changed.include?(@key)) { "the event names #{changed}, not #{@key.inspect}" }
      end

      step(/the client should be in (ready|stale|error) state/) do |state|
        deadline = now + @config.ready_timeout
        sleep 0.01 until @client.provider_status == state.upcase || now > deadline
        check(@client.provider_status == state.upcase) do
          "the client is #{@client.provider_status}, not #{state.upcase}, after #{@config.ready_timeout} s"
        end
      end

      step(/the flag was modified/) do
        within("changing the flag") { @config.control.change_flag }
      end

      step(/the connection is lost/) do
        within("cutting the connection") { @config.control.disconnect }
      end

      step(/the connection is restored/) do
        within("restoring the connection") { @config.control.reconnect }
      end

      private

      def perform(step)
        matches = STEPS.filter_map { |pattern, definition| (match = pattern.match(step.text)) && [definition, match.captures] }
        raise Error, "#{matches.size} step definitions match" unless matches.size == 1

        definition, arguments = matches.first
        arguments << step.table if step.table
        instance_exec(*arguments, &definition)
      rescue StandardError, ScriptError => e
        raise Error, "step \"#{step.text}\": #{e.message}"
      end

      def create_provider(factory)
        @provider = within("creating the provider") { factory.call }
        raise Error, "the factory returned no provider" unless @provider

        check_lifecycle if @scenario.tags.include?(CAPABILITIES.fetch(:lifecycle))
        @client = @api.build_client(domain: @config.name)
      end

      # Without init the SDK says ready by itself, and without shutdown there is nothing to wait for:
      # the scenarios would pass and prove nothing.
      def check_lifecycle
        missing = %i[init shutdown].reject { |method| @provider.respond_to?(method) }
        check(missing.empty?) { "@lifecycle is claimed, but the provider has no #{missing.join(" and no ")}" }
      end

      # Passes init what the SDK would pass it.
      def initialize_provider
        parameters = @provider.method(:init).parameters
        takes_context = parameters.any? { |kind, _| %i[req opt rest].include?(kind) }
        arguments = takes_context ? [@api.evaluation_context] : []
        takes_domain = parameters.any? do |kind, name|
          (%i[key keyreq].include?(kind) && name == :domain) || (kind == :keyrest && name != :**)
        end
        @provider.init(*arguments, **(takes_domain ? {domain: @config.name} : {}))
      end

      # Records what the provider throws, for "no exception should have been thrown".
      def call_provider(what, &call)
        @called = true
        within(what, &call)
        true
      rescue Error => e
        @thrown << e.message
        false
      rescue StandardError, ScriptError => e
        @thrown << "#{what} raised #{e.class}: #{e.message}"
        false
      end

      # Runs the call on a thread of its own, so that a provider that hangs cannot hang the run.
      def within(what)
        outcome = Thread::Queue.new
        Thread.new do
          outcome << [true, yield]
        rescue Exception => e # rubocop:disable Lint/RescueException -- the caller gets whatever was raised
          outcome << [false, e]
        end
        returned, result = outcome.pop(timeout: @config.ready_timeout)
        raise Error, "#{what} did not finish within #{@config.ready_timeout} s" if returned.nil?
        raise result unless returned

        result
      end

      def await(kind, limit)
        queue = @handlers.fetch(kind) { raise Error, "the scenario added no #{kind} event handler" }
        @received[kind] = queue.pop(timeout: limit)
        check(@received[kind]) { "no #{kind} event within #{limit} s" }
      end

      def details
        @details || raise(Error, @thrown.last || "the flag was not evaluated")
      end

      def parse(type, text)
        case type
        when "Boolean" then {"true" => true, "false" => false}.fetch(text)
        when "Integer" then Integer(text, 10)
        when "Float" then Float(text)
        when "Object" then JSON.parse(text)
        else text
        end
      end

      # The class has to match too: 10 == 10.0 in Ruby.
      def expect_detail(what, expected, actual)
        check(actual.is_a?(expected.class) && actual == expected) do
          error = [details.error_code, details.error_message].compact.join(": ")
          "#{what} should be #{show(expected)}, but is #{show(actual)}#{" (error: #{error})" unless error.empty?}"
        end
      end

      def show(value) = value.nil? ? "nil" : "#{value.inspect} (#{value.class})"

      def check(holds)
        raise Error, yield unless holds
      end

      def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end
    private_constant :ScenarioRun
  end
end
