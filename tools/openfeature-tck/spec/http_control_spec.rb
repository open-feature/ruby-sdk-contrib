# frozen_string_literal: true

require "spec_helper"

module OpenFeature
  module TCK
    RSpec.describe HttpControl do
      let(:answers) { {} }
      let(:api) { ControlApi.new(answers) }
      let(:control) { HttpControl.new(api.url) }

      after { api.close }

      def start(timeout: 2) = control.send(:start, timeout)

      it "says that it uses the control API" do
        expect(control.backend_type).to eq(:http)
      end

      it "starts the backend for the first scenario and resets it for the next ones" do
        3.times { control.prepare_scenario }

        expect(api.requests).to eq(["POST /start?config=default", "POST /reset", "POST /reset"])
      end

      [404, 501].each do |status|
        it "starts again where /reset answers #{status}, and asks for it once" do
          answers["/reset"] = status

          3.times { control.prepare_scenario }

          expect(api.requests).to eq(["POST /start?config=default", "POST /reset", "POST /start?config=default", "POST /start?config=default"])
        end
      end

      it "starts the backend again after a lost connection" do
        control.prepare_scenario
        control.disconnect
        control.prepare_scenario

        expect(api.requests).to eq(["POST /start?config=default", "POST /stop", "POST /start?config=default"])
      end

      it "starts the backend again for a second suite that uses the same control" do
        2.times do
          start
          control.prepare_scenario
        end

        expect(api.requests.grep(/POST/)).to eq(["POST /start?config=default"] * 2)
      end

      it "changes a flag and restores the connection" do
        control.change_flag
        control.reconnect

        expect(api.requests).to eq(["POST /change", "POST /start?config=default"])
      end

      it "encodes the name of the configuration" do
        HttpControl.new("#{api.url}/", configuration: "a b&c").reconnect

        expect(api.requests).to eq(["POST /start?config=a%20b%26c"])
      end

      [202, 404, 500].each do |status|
        it "takes #{status} for a failure of /change, /stop and /start" do
          answers.merge!("/change" => status, "/stop" => status, "/start" => status)

          expect { control.change_flag }.to raise_error(Error, "POST /change of the control API answered #{status}")
          expect { control.disconnect }.to raise_error(Error, /POST \/stop of the control API answered #{status}/)
          expect { control.prepare_scenario }.to raise_error(Error, /answered #{status}/)
        end
      end

      [202, 500].each do |status|
        it "takes #{status} for a failure of /reset" do
          control.prepare_scenario
          answers["/reset"] = status

          expect { control.prepare_scenario }.to raise_error(Error, "POST /reset of the control API answered #{status}")
        end
      end

      it "sets no time limit of its own on a call, so that a raised ready timeout holds" do
        allow(Net::HTTP).to receive(:start).and_call_original

        control.change_flag

        expect(Net::HTTP).to have_received(:start)
          .with("127.0.0.1", api.port, hash_including(open_timeout: nil, read_timeout: nil))
      end

      [200, 404].each do |status|
        it "is ready when /healthz answers #{status}" do
          answers["/healthz"] = status

          expect { start }.not_to raise_error
          expect(api.requests).to eq(["GET /healthz"])
        end
      end

      it "waits for the control API within the startup timeout, and not longer" do
        answers["/healthz"] = 503

        expect { start(timeout: 0.3) }.to raise_error(Error, /is not ready after 0.3 s: \/healthz answered 503/)
        expect(api.requests.size).to be > 1
      end

      it "gives no result when nothing listens" do
        url = api.url
        api.close
        run = run_suite(control: HttpControl.new(url), new_provider: -> {}, only: /\A\z/, startup_timeout: 0.2)
        run.start

        expect(run.verdict.to_s).to start_with("tck [test]: conformance NO RESULT: the backend did not start: the control API at #{url}")
      end

      it "fails a suite whose backend never answers, without running a scenario" do
        url = api.url
        api.close
        code = ChildProcess::SUITE.sub("new_provider: control.method(:new_provider)", "new_provider: -> {}")
          .sub("OpenFeature::TCK::InMemoryControl.new", "OpenFeature::TCK::HttpControl.new(#{url.inspect})")
          .sub("capabilities: %i[object]", "startup_timeout: 0.2")

        output, status = rspec(code:)

        expect(status.exitstatus).to eq(1), output
        expect(output).to include("tck [child]: conformance NO RESULT: the backend did not start", "0 failures, 65 pending")
        expect(api.requests).to be_empty
      end
    end
  end
end
