# frozen_string_literal: true

require "spec_helper"

module OpenFeature
  module TCK
    RSpec.describe ComposeControl do
      let(:directory) { Dir.mktmpdir }
      let(:api) { ControlApi.new }
      let(:file) { "#{directory}/docker-compose.yaml" }
      let(:control) { ComposeControl.new(file) }

      around do |example|
        environment = ENV.to_h
        File.write(file, "services: {}\n")
        ENV.update("PATH" => "#{__dir__}/support/bin:#{ENV["PATH"]}", "FAKE_DOCKER" => directory,
          "FAKE_DOCKER_CONTROL_PORT" => api.port.to_s)
        ENV.delete("DOCKER_HOST")
        example.run
      ensure
        ENV.replace(environment)
        api.close
        FileUtils.remove_entry(directory)
      end

      after { control.send(:stop) }

      # The docker compose subcommands that ran, without the options every one of them gets.
      def commands
        return [] unless File.exist?("#{directory}/log")

        File.readlines("#{directory}/log", chomp: true).map do |line|
          expect(line).to match(/\Acompose --project-name openfeature-tck-\d+-\h{6} --file #{Regexp.escape(file)} /)
          line.split(" ", 6).last
        end
      end

      def start(timeout: 2) = control.send(:start, timeout)

      it "is a control over HTTP" do
        expect(control.backend_type).to eq(:http)
      end

      it "pulls, starts, waits for the control API and removes the stack" do
        start
        control.send(:stop)

        expect(commands).to eq([
          "pull --quiet --policy missing",
          "up --detach --wait",
          "port backend 8080",
          "down --volumes --timeout 5"
        ])
        expect(api.requests).to eq(["GET /healthz"])
      end

      it "gives the address of a port, on 127.0.0.1 for one that listens on everything" do
        start

        expect(control.host).to eq("127.0.0.1")
        expect(control.port(8013)).to eq(32_768)
      end

      it "gives the host of a remote engine" do
        ENV["DOCKER_HOST"] = "tcp://192.0.2.7:2375"

        expect(control.host).to eq("192.0.2.7")
      end

      it "changes the backend on the published port" do
        start
        control.prepare_scenario

        expect(api.requests).to eq(["GET /healthz", "POST /start?config=default"])
      end

      it "says which port is not published" do
        ENV["FAKE_DOCKER_PUBLISHED"] = ":0"
        start

        expect { control.port(8013) }.to raise_error(Error, "the service backend publishes no port 8013: list it under ports:")
      end

      it "gives no result when up fails, and removes what is there" do
        ENV["FAKE_DOCKER_FAILS"] = "up"
        run = run_suite(control:, new_provider: -> {}, only: /\A\z/)
        run.start
        run.stop

        expect(run.verdict.to_s)
          .to eq("tck [test]: conformance NO RESULT: the backend did not start: docker compose up failed: no such image")
        expect(commands.last).to eq("down --volumes --timeout 5")
      end

      it "cuts off an up that hangs, and removes the stack" do
        ENV["FAKE_DOCKER_HANGS"] = "up"

        started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        expect { start(timeout: 0.5) }.to raise_error(Error, "docker compose up did not finish within 0.5 s")
        expect(Process.clock_gettime(Process::CLOCK_MONOTONIC) - started).to be < 5
        expect { Process.kill(0, Integer(File.read("#{directory}/pid"))) }.to raise_error(Errno::ESRCH)
        control.send(:stop)
        expect(commands.last).to eq("down --volumes --timeout 5")
      end

      it "starts nothing when the images cannot be pulled" do
        ENV["FAKE_DOCKER_FAILS"] = "pull"

        expect { start }.to raise_error(Error, "docker compose pull failed: no such image")
        control.send(:stop)
        expect(commands).to eq(["pull --quiet --policy missing"])
      end

      it "fails the verdict when the stack cannot be removed" do
        ENV["FAKE_DOCKER_FAILS"] = "down"
        run = run_suite(control:, new_provider: InMemoryControl.new.method(:new_provider), only: /\A\z/)
        run.start
        run.stop
        ENV.delete("FAKE_DOCKER_FAILS")

        expect(run.verdict.to_s).to include("removing the backend failed: docker compose down failed: no such image")
      end

      it "refuses a file that does not exist" do
        File.delete(file)

        expect { start }.to raise_error(Error, "#{file} does not exist")
        expect(commands).to be_empty
      end

      describe "in a suite of its own process" do
        def suite(code = ChildProcess::SUITE)
          code.sub("control = OpenFeature::TCK::InMemoryControl.new", <<~RUBY)
            control = OpenFeature::TCK::ComposeControl.new(#{file.inspect})
            control.define_singleton_method(:prepare_scenario) {}
            memory = OpenFeature::TCK::InMemoryControl.new
          RUBY
            .gsub("control.method(:new_provider)", "memory.method(:new_provider)")
            .gsub("control.new_provider", "memory.new_provider")
        end

        def downs = commands.grep(/\Adown/).size

        it "starts the stack once and removes it once, whether the suite passes or fails" do
          [ChildProcess::SUITE, ChildProcess::FAILING_SUITE].each do |code|
            File.delete("#{directory}/log") if File.exist?("#{directory}/log")

            output, = rspec(code: suite(code))

            expect(output).to include("backend control: http")
            expect(commands.grep(/\Aup/).size).to eq(1), output
            expect(downs).to eq(1), output
          end
        end

        it "removes the stack at exit when no after hook did" do
          output, = ruby("require \"openfeature/tck\"\nOpenFeature::TCK::ComposeControl.new(#{file.inspect}).send(:start, 2)\n")

          expect(downs).to eq(1), output
        end

        it "leaves the stack to the process that started it" do
          output, = ruby(<<~RUBY)
            require "openfeature/tck"
            control = OpenFeature::TCK::ComposeControl.new(#{file.inspect})
            control.send(:start, 2)
            Process.wait(fork {})
            puts "removed by the fork: \#{File.read(#{"#{directory}/log".inspect}).include?(" down ")}"
          RUBY

          expect(output).to include("removed by the fork: false")
          expect(downs).to eq(1)
        end
      end
    end
  end
end
