# frozen_string_literal: true

# A backend that can go away and a provider with a real lifecycle, all in this process.
class ControllableControl
  def initialize(up: true)
    @up = up
  end

  def backend_type = :controllable

  def up? = @up

  def prepare_scenario
    @up = true
  end

  def new_provider
    @provider = ControllableProvider.new(self)
  end

  def new_unavailable_provider = ControllableProvider.new(ControllableControl.new(up: false))

  def change_flag = @provider.change_flag

  def disconnect
    @up = false
    @provider.emit_event(OpenFeature::SDK::ProviderEvent::PROVIDER_STALE)
  end

  def reconnect
    @up = true
    @provider.emit_event(OpenFeature::SDK::ProviderEvent::PROVIDER_READY)
  end
end

class ControllableProvider
  include OpenFeature::SDK::Provider::EventEmitter

  attr_reader :metadata

  def initialize(backend)
    @backend = backend
    @metadata = OpenFeature::SDK::Provider::ProviderMetadata.new(name: "controllable")
  end

  def emits_lifecycle_events? = true

  def init(_context = nil)
    unless @backend.up?
      emit_event(OpenFeature::SDK::ProviderEvent::PROVIDER_ERROR, error_code: "GENERAL", message: "the backend is down")
      raise "the backend is down"
    end

    @store = OpenFeature::TCK::InMemoryControl.new
    @flags = @store.new_provider
    # Like a provider with a stream: the ready event comes from another thread, after init has returned.
    Thread.new do
      sleep 0.005
      emit_event(OpenFeature::SDK::ProviderEvent::PROVIDER_READY)
    end
  end

  def shutdown
    @flags = nil
  end

  def change_flag
    @store.change_flag
    emit_event(OpenFeature::SDK::ProviderEvent::PROVIDER_CONFIGURATION_CHANGED, flags_changed: ["changing-flag"])
  end

  %w[boolean string integer float object].each do |type|
    define_method(:"fetch_#{type}_value") do |**arguments|
      next @flags.public_send(:"fetch_#{type}_value", **arguments) if @flags

      OpenFeature::SDK::Provider::ResolutionDetails.new(value: arguments[:default_value], error_code: "PROVIDER_NOT_READY", reason: "ERROR")
    end
  end
end
