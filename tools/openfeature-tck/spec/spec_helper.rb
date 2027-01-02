# frozen_string_literal: true

require "fileutils"
require "tmpdir"

require "openfeature/tck"
require_relative "support/child_process"
require_relative "support/control_api"
require_relative "support/controllable"
require_relative "support/helpers"

RSpec.configure do |config|
  config.include Helpers
  config.include ChildProcess
end
