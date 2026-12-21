# frozen_string_literal: true

require "uri"

module OpenFeature
  module OFREP
    # Falls back to OFREP_ENDPOINT, OFREP_HEADERS and OFREP_TIMEOUT_MS when options are not passed.
    class Configuration
      DEFAULT_TIMEOUT = 10

      attr_reader :base_url, :headers, :timeout

      def initialize(base_url: nil, headers: nil, timeout: nil)
        base_url ||= env("OFREP_ENDPOINT")
        validate_base_url(base_url)
        @base_url = base_url
        @headers = headers || headers_from_env
        @timeout = timeout || timeout_from_env
      end

      private

      def env(name)
        value = ENV[name]
        value unless value.nil? || value.strip.empty?
      end

      def headers_from_env
        raw = env("OFREP_HEADERS")
        return {} unless raw

        URI.decode_uri_component(raw).split(",").each_with_object({}) do |pair, headers|
          name, separator, value = pair.partition("=")
          name = name.strip
          if separator.empty? || name.empty?
            warn "OFREP: ignoring malformed OFREP_HEADERS entry: #{pair.strip.inspect}"
            next
          end
          headers[name] = value.strip
        end
      rescue ArgumentError
        warn "OFREP: ignoring OFREP_HEADERS, value is not valid percent-encoding"
        {}
      end

      def timeout_from_env
        raw = env("OFREP_TIMEOUT_MS")
        return DEFAULT_TIMEOUT unless raw

        milliseconds = Integer(raw.strip, 10, exception: false)
        if milliseconds.nil? || milliseconds <= 0
          warn "OFREP: ignoring OFREP_TIMEOUT_MS=#{raw.inspect}, expected a positive integer; using #{DEFAULT_TIMEOUT}s"
          return DEFAULT_TIMEOUT
        end

        milliseconds / 1000.0
      end

      def validate_base_url(base_url)
        raise ArgumentError, "base_url is required" if base_url.nil? || base_url.empty?

        uri = URI.parse(base_url)
        raise ArgumentError, "Invalid URL for base_url: #{base_url}" unless uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)
      rescue URI::InvalidURIError
        raise ArgumentError, "Invalid URL for base_url: #{base_url}"
      end
    end
  end
end
