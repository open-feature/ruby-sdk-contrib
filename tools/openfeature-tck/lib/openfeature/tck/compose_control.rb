# frozen_string_literal: true

require "open3"
require "securerandom"

module OpenFeature
  module TCK
    # Starts the backend from a Compose file, once per suite, removes it at the end, and changes it over its control
    # API. It needs the docker compose command; for Podman, set DOCKER_HOST to its socket.
    class ComposeControl < HttpControl
      # file:: the Compose file. It publishes the ports of the service without choosing the host ports.
      # service:: the service with the control API and the ports the provider uses
      # control_port:: the port of the control API in the container
      # configuration:: of the backend that serves the canonical flag set
      def initialize(file, service: "backend", control_port: 8080, configuration: "default")
        super(nil, configuration:)
        @file = File.expand_path(file)
        @service = service
        @control_port = control_port
        @project = "openfeature-tck-#{Process.pid}-#{SecureRandom.hex(3)}"
        @addresses = {}
        # The process that started the stack, which alone may remove it.
        @owner = nil
      end

      # Where the backend can be reached. Known only while the suite runs, so ask in new_provider.
      def host = address(@control_port).first

      # The host port for a port of the service.
      def port(container_port) = address(container_port).last

      private

      def url = "http://#{host.include?(":") ? "[#{host}]" : host}:#{port(@control_port)}"

      def start(timeout)
        raise Error, "#{@file} does not exist" unless File.file?(@file)

        # Pulling has no limit: how long it takes says nothing about the backend.
        compose("pull", "--quiet", "--policy", "missing", timeout: nil)
        @owner = Process.pid
        # For a run that ends before its after hook does.
        at_exit { stop }
        deadline = now + timeout
        compose("up", "--detach", "--wait", timeout:)
        super(deadline - now)
      end

      def stop
        return unless @owner == Process.pid

        compose("down", "--volumes", "--timeout", "5", timeout: 60)
        @owner = nil
        @addresses.clear
      end

      def address(container_port)
        @addresses[container_port] ||= begin
          line = compose("port", @service, container_port.to_s, timeout: 10).lines.first.to_s.strip
          host, _, port = line.rpartition(":")
          unless port.to_i.positive?
            raise Error, "the service #{@service} publishes no port #{container_port}: list it under ports:"
          end

          [reachable(host.delete("[]")), port.to_i]
        end
      end

      # An address that listens on everything is reached on the machine that runs the containers.
      def reachable(host)
        return host unless ["0.0.0.0", "::"].include?(host)

        docker = URI(ENV.fetch("DOCKER_HOST", ""))
        %w[tcp http https ssh].include?(docker.scheme) ? docker.hostname : "127.0.0.1"
      end

      # What docker compose printed. A timeout of nil waits as long as it takes.
      def compose(*arguments, timeout:)
        command = ["docker", "compose", "--project-name", @project, "--file", @file, *arguments]
        Open3.popen3(*command, pgroup: true) do |stdin, stdout, stderr, process|
          stdin.close
          output = [stdout, stderr].map { |stream| Thread.new { stream.read } }
          raise Error, "docker compose #{arguments.first} did not finish within #{timeout} s" unless process.join(timeout)

          printed, errors = output.map(&:value)
          raise Error, "docker compose #{arguments.first} failed: #{errors.strip}" unless process.value.success?

          printed
        ensure
          if process.alive?
            terminate(process)
            output.each { |reader| reader.join(1) }
          end
        end
      end

      # The whole process group, as docker runs compose in a process of its own.
      def terminate(process)
        Process.kill("TERM", -process.pid)
        Process.kill("KILL", -process.pid) unless process.join(10)
      rescue Errno::ESRCH
        # it ended by itself
      end
    end
  end
end
