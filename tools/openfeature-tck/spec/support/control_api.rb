# frozen_string_literal: true

require "socket"

# A control API that answers each path with what the test says, and records what it was asked.
class ControlApi
  attr_reader :requests, :port

  def initialize(answers = {})
    @answers = answers
    @requests = []
    @server = TCPServer.new("127.0.0.1", 0)
    @port = @server.addr[1]
    @thread = Thread.new { loop { serve(@server.accept) } }
  end

  def url = "http://127.0.0.1:#{port}"

  def close
    @thread.kill.join
    @server.close
  end

  private

  def serve(socket)
    method, target = socket.gets.split
    nil until socket.gets.to_s.strip.empty?
    @requests << "#{method} #{target}"
    status = @answers.fetch(target[/[^?]+/], 200)
    socket.write("HTTP/1.1 #{status} Answer\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
    socket.close
  end
end
