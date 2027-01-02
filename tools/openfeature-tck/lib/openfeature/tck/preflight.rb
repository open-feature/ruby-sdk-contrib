# frozen_string_literal: true

module OpenFeature
  module TCK
    # What has to hold before a run. If it does not, there is no result.
    module Preflight
      class << self
        def check(config, scenarios)
          check_tags(scenarios)
          check_factories_and_control(config)
          check_claims(config, scenarios)
          check_deviations(config, scenarios)
        end

        private

        # The scenarios and the capability table have to agree, or the run asks other questions than it claims to.
        def check_tags(scenarios)
          scenarios.each do |scenario|
            reserved = scenario.tags & RESERVED.values
            demand(reserved.empty?) { "#{scenario.id} carries #{reserved.join(" ")}, which is reserved" }
            unknown = scenario.tags - CAPABILITIES.values
            demand(unknown.empty?) { "#{scenario.id} carries #{unknown.join(" ")}, which this suite does not know" }
          end

          unused = CAPABILITIES.values - scenarios.flat_map(&:tags)
          demand(unused.empty?) { "no scenario carries #{unused.join(" ")}" }
        end

        def check_factories_and_control(config)
          demand(!config.name.to_s.strip.empty?) { "the suite needs a name" }
          demand(config.new_provider.respond_to?(:call)) { "new_provider has to be callable" }
          demand(config.control.respond_to?(:backend_type)) do
            "the control has no backend_type, so the output could not say how the backend was changed"
          end
          %i[prepare_scenario change_flag].each do |method|
            demand(config.control.respond_to?(method)) { "the control has no #{method}" }
          end
        end

        def check_claims(config, scenarios)
          config.capabilities.each do |capability|
            demand(!RESERVED.key?(capability)) { "#{capability.inspect} is reserved: no scenario can test it yet" }
            demand(CAPABILITIES.key?(capability)) { "there is no capability #{capability.inspect}" }
          end

          demand(!config.claims?(:unavailable) || config.new_unavailable_provider.respond_to?(:call)) do
            ":unavailable is claimed, so new_unavailable_provider is needed"
          end
          demand(!config.claims?(:stale) || %i[disconnect reconnect].all? { |method| config.control.respond_to?(method) }) do
            ":stale is claimed, so the control needs disconnect and reconnect"
          end

          config.capabilities.each { |capability| check_testable(capability, config.claimed_tags, scenarios) }
        end

        # Claiming only :events is untestable: both its scenarios need another capability as well.
        def check_testable(capability, claimed, scenarios)
          tag = CAPABILITIES.fetch(capability)
          missing = scenarios.select { |scenario| scenario.tags.include?(tag) }.map { |scenario| scenario.tags - claimed }

          demand(missing.any?(&:empty?)) do
            fewest = missing.map(&:size).min
            options = missing.select { |tags| tags.size == fewest }.map { |tags| tags.map { |t| describe(t) }.join(" and ") }
            "#{capability.inspect} is claimed, but no scenario can test it without #{options.uniq.join(", or ")}"
          end
        end

        def check_deviations(config, scenarios)
          config.known_deviations.each do |deviation|
            entry = "the known deviation #{deviation.summary.inspect}"
            if (capability = deviation.capability)
              demand(CAPABILITIES.key?(capability)) { "#{entry} names #{capability.inspect}, which is no capability" }
              demand(!config.claims?(capability)) { "#{entry} names #{capability.inspect}, which is claimed and has to pass" }
            else
              named = scenarios.select { |scenario| scenario.name == deviation.scenario }
              demand(named.any? && named.all?(&:basic?)) do
                "#{entry} names #{deviation.scenario.inspect}, which is not a basic scenario"
              end
            end
          end
        end

        def describe(tag) = "#{tag} (#{CAPABILITIES.key(tag).inspect})"

        def demand(holds)
          raise Error, yield unless holds
        end
      end
    end
    private_constant :Preflight
  end
end
