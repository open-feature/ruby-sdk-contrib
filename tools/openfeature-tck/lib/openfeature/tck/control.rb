# frozen_string_literal: true

require "net/http"
require "uri"

module OpenFeature
  module TCK
    # Changes the SDK's in-memory provider. It is the example for a provider without a backend; a provider that has
    # one must not be changed from inside the process.
    class InMemoryControl
      # The one targeting rule of the flag set: this key resolves "hit", any other the default variant.
      TARGETING_KEY = "5c3d8535-f81a-4478-a6d3-afaa4d51199e"
      private_constant :TARGETING_KEY

      def backend_type = :in_process

      # A new provider for the next scenario, with the canonical flag set.
      def new_provider
        @provider = OpenFeature::SDK::Provider::InMemoryProvider.new(flags)
      end

      # Nothing to do: every scenario gets a new provider.
      def prepare_scenario
      end

      def change_flag
        flag = flags.fetch("changing-flag")
        flag.default_variant = (flag.variants.keys - [flag.default_variant]).first
        @provider.add_flag(flag_key: "changing-flag", value: flag)
      end

      private

      def flags
        TCK.canonical_flags.fetch("flags").transform_values do |flag|
          OpenFeature::SDK::Provider::InMemoryProvider::Flag.new(
            variants: flag.fetch("variants"),
            default_variant: flag.fetch("defaultVariant"),
            disabled: flag.fetch("state") == "DISABLED",
            context_evaluator: flag["targeting"] && ->(context) { "hit" if context&.targeting_key == TARGETING_KEY }
          )
        end
      end
    end

    # Changes a backend that already runs, over the control API of the specification (openapi/control-api.yaml).
    class HttpControl
      # url:: of the control API, such as "http://127.0.0.1:8080"
      # configuration:: of the backend that serves the canonical flag set
      def initialize(url, configuration: "default")
        @url = url
        @configuration = configuration
        # /reset neither starts a backend nor chooses its configuration: the first scenario and each one after an
        # outage use /start.
        @needs_start = true
        @has_reset = true
      end

      def backend_type = :http

      def prepare_scenario
        unless @needs_start || !@has_reset
          status = post("reset")
          return require_ok("reset", status) unless %w[404 501].include?(status)

          @has_reset = false
        end
        reconnect
        @needs_start = false
      end

      def change_flag = require_ok("change", post("change"))

      def disconnect
        @needs_start = true
        require_ok("stop", post("stop"))
      end

      def reconnect
        path = "start?config=#{URI.encode_uri_component(@configuration)}"
        require_ok(path, post(path))
      end

      private

      attr_reader :url

      # Waits until the control API answers. A 404 counts, as /healthz is optional. Nothing waits after any other
      # call: the backend answers once the change is in effect.
      def start(timeout)
        @needs_start = true
        deadline = now + timeout
        begin
          status = request("healthz", timeout: [deadline - now, 0.1].max) { |http, path| http.get(path) }
          raise Error, "/healthz answered #{status}" unless %w[200 404].include?(status)
        rescue => e
          raise Error, "the control API at #{url} is not ready after #{timeout} s: #{e.message}" if now >= deadline

          sleep 0.1
          retry
        end
      end

      def stop
      end

      # Without a limit of its own: the suite cuts off every control call at the ready timeout, however long it is.
      def post(path)
        request(path, timeout: nil) { |http, target| http.post(target, "") }
      end

      def request(path, timeout:)
        uri = URI("#{url.chomp("/")}/#{path}")
        options = {use_ssl: uri.scheme == "https", open_timeout: timeout, read_timeout: timeout, max_retries: 0}
        Net::HTTP.start(uri.hostname, uri.port, **options) { |http| yield(http, uri.request_uri).code }
      end

      def require_ok(path, status)
        raise Error, "POST /#{path} of the control API answered #{status}" unless status == "200"
      end

      def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end
  end
end
