# frozen_string_literal: true

require "spec_helper"

RSpec.describe OpenFeature::OFREP::Configuration do
  context "#initialization" do
    it "creates a valid configuration with required params" do
      config = described_class.new(base_url: "http://localhost:8080")
      expect(config.base_url).to eq("http://localhost:8080")
      expect(config.headers).to eq({})
      expect(config.timeout).to eq(10)
    end

    it "creates a valid configuration with all params" do
      config = described_class.new(
        base_url: "https://example.com",
        headers: {"Authorization" => "Bearer token"},
        timeout: 30
      )
      expect(config.base_url).to eq("https://example.com")
      expect(config.headers).to eq({"Authorization" => "Bearer token"})
      expect(config.timeout).to eq(30)
    end

    it "raises if base_url is nil" do
      expect { described_class.new(base_url: nil) }.to raise_error(ArgumentError, "base_url is required")
    end

    it "raises if base_url is empty" do
      expect { described_class.new(base_url: "") }.to raise_error(ArgumentError, "base_url is required")
    end

    it "raises if base_url is invalid" do
      expect { described_class.new(base_url: "invalid_url") }.to raise_error(ArgumentError, "Invalid URL for base_url: invalid_url")
    end

    it "raises if base_url is not http" do
      expect { described_class.new(base_url: "ftp://example.com") }.to raise_error(ArgumentError, "Invalid URL for base_url: ftp://example.com")
    end
  end

  context "environment variables" do
    around do |example|
      saved = ENV.to_h.slice("OFREP_ENDPOINT", "OFREP_HEADERS", "OFREP_TIMEOUT_MS")
      %w[OFREP_ENDPOINT OFREP_HEADERS OFREP_TIMEOUT_MS].each { |k| ENV.delete(k) }
      example.run
    ensure
      %w[OFREP_ENDPOINT OFREP_HEADERS OFREP_TIMEOUT_MS].each { |k| ENV.delete(k) }
      saved.each { |k, v| ENV[k] = v }
    end

    it "reads all three variables when nothing is passed" do
      ENV["OFREP_ENDPOINT"] = "https://flags.example.com"
      ENV["OFREP_HEADERS"] = "Authorization=Bearer%20token,X-Custom=a=b"
      ENV["OFREP_TIMEOUT_MS"] = "2500"

      config = described_class.new
      expect(config.base_url).to eq("https://flags.example.com")
      expect(config.headers).to eq({"Authorization" => "Bearer token", "X-Custom" => "a=b"})
      expect(config.timeout).to eq(2.5)
    end

    it "uses the existing defaults when no variable is set" do
      config = described_class.new(base_url: "http://localhost:8080")
      expect(config.headers).to eq({})
      expect(config.timeout).to eq(10)
    end

    it "prefers explicit options over the environment" do
      ENV["OFREP_ENDPOINT"] = "https://env.example.com"
      ENV["OFREP_HEADERS"] = "X-Env=1"
      ENV["OFREP_TIMEOUT_MS"] = "2500"

      config = described_class.new(base_url: "https://code.example.com", headers: {"X-Code" => "1"}, timeout: 3)
      expect(config.base_url).to eq("https://code.example.com")
      expect(config.headers).to eq({"X-Code" => "1"})
      expect(config.timeout).to eq(3)
    end

    it "treats empty variables as unset" do
      ENV["OFREP_ENDPOINT"] = ""
      expect { described_class.new }.to raise_error(ArgumentError, "base_url is required")
    end

    it "rejects an invalid OFREP_ENDPOINT" do
      ENV["OFREP_ENDPOINT"] = "ftp://example.com"
      expect { described_class.new }.to raise_error(ArgumentError, "Invalid URL for base_url: ftp://example.com")
    end

    it "decodes the whole OFREP_HEADERS value and always splits on commas" do
      ENV["OFREP_HEADERS"] = "A=1%2C B=2, C = 3 "
      config = described_class.new(base_url: "http://localhost:8080")
      expect(config.headers).to eq({"A" => "1", "B" => "2", "C" => "3"})
    end

    it "keeps plus signs in OFREP_HEADERS" do
      ENV["OFREP_HEADERS"] = "A=1+2"
      expect(described_class.new(base_url: "http://localhost:8080").headers).to eq({"A" => "1+2"})
    end

    it "skips malformed OFREP_HEADERS entries with a warning" do
      ENV["OFREP_HEADERS"] = "NoEquals,=empty-name,Good=yes"
      config = nil
      expect { config = described_class.new(base_url: "http://localhost:8080") }
        .to output(/NoEquals.*\n.*=empty-name/m).to_stderr
      expect(config.headers).to eq({"Good" => "yes"})
    end

    it "ignores OFREP_HEADERS that is not valid percent-encoding" do
      ENV["OFREP_HEADERS"] = "A=%zz"
      config = nil
      expect { config = described_class.new(base_url: "http://localhost:8080") }.to output(/percent-encoding/).to_stderr
      expect(config.headers).to eq({})
    end

    ["abc", "0", "-5", "1.5"].each do |value|
      it "falls back to 10s with a warning for OFREP_TIMEOUT_MS=#{value.inspect}" do
        ENV["OFREP_TIMEOUT_MS"] = value
        config = nil
        expect { config = described_class.new(base_url: "http://localhost:8080") }.to output(/OFREP_TIMEOUT_MS/).to_stderr
        expect(config.timeout).to eq(10)
      end
    end
  end
end
