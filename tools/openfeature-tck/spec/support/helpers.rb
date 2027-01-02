# frozen_string_literal: true

module Helpers
  FakeControl = Struct.new(:backend_type, :prepare_scenario, :change_flag, :new_provider)

  IN_MEMORY_CAPABILITIES = %i[
    events configuration_change object variants disabled_flags targeting
    standard_reasons string_typing fully_typed_values large_integers
  ].freeze

  # All but numeric_coercion, which the flags of the in-memory provider do not do.
  CONTROLLABLE_CAPABILITIES = (IN_MEMORY_CAPABILITIES + %i[lifecycle reinitialization stale unavailable]).freeze

  def build_config(control: OpenFeature::TCK::InMemoryControl.new, **options)
    new_provider = control.respond_to?(:new_provider) ? control.method(:new_provider) : -> {}
    OpenFeature::TCK.const_get(:Config).new(name: "test", control:, new_provider:, new_unavailable_provider: -> {},
      capabilities: [], known_deviations: [], event_timeout: 1, ready_timeout: 2, startup_timeout: 2, **options)
  end

  def controllable_config(control: ControllableControl.new, **options)
    build_config(control:, new_unavailable_provider: control.method(:new_unavailable_provider),
      capabilities: CONTROLLABLE_CAPABILITIES, **options)
  end

  # Runs the scenarios whose name matches, without a test runner around them.
  def run_suite(config = nil, only: //, **options)
    run = OpenFeature::TCK.const_get(:Run).new(config || build_config(**options))
    run.scenarios.each do |scenario|
      run.run(scenario) if scenario.status == :did_not_run && scenario.name.match?(only)
    rescue OpenFeature::TCK::Error
      # the scenario keeps its failure
    end
    run
  end

  def tally(run) = {passed: 0, failed: 0, skipped: 0}.merge(run.scenarios.map(&:status).tally)

  def failures(run) = run.scenarios.select { |scenario| scenario.status == :failed }.map { |s| "#{s.id}: #{s.reason}" }
end
