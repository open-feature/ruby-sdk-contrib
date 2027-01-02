# frozen_string_literal: true

module Helpers
  FakeControl = Struct.new(:backend_type, :prepare_scenario, :change_flag, :new_provider)

  def build_config(control: FakeControl.new(:fake), **options)
    OpenFeature::TCK.const_get(:Config).new(name: "test", control:, new_provider: -> {}, new_unavailable_provider: -> {},
      capabilities: [], known_deviations: [], event_timeout: 1, ready_timeout: 2, startup_timeout: 2, **options)
  end
end
