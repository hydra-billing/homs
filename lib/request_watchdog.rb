# Kills the worker process when a request runs longer than the timeout (the replacement for unicorn's `timeout`).
#
# The middleware is inserted first in the stack, so the measured time covers the whole request: middleware,
# assets, the ActionCable handshake. The watcher thread is started by the puma config (config/puma/production.rb)
# in each worker; without it the middleware only records the start time.
#
# Workers run one thread each, so a single class-level value is enough.
class RequestWatchdog
  class << self
    attr_accessor :started_at

    def monotonic
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end

    # True when a request is running and has been running for more than +timeout+ seconds.
    def expired?(timeout, now = monotonic)
      started = started_at
      !started.nil? && now - started > timeout
    end

    # SIGKILL, not SIGTERM: a stuck request would block a graceful stop (unicorn also killed with SIGKILL).
    def start(timeout)
      Thread.new do
        loop do
          sleep 1
          next unless expired?(timeout)

          warn "[#{Process.pid}] ! Killing worker: a request has run for more than #{timeout} seconds"
          Process.kill(:KILL, Process.pid)
        end
      end
    end
  end

  def initialize(app)
    @app = app
  end

  # The timer covers the app call, not writing the response body.
  def call(env)
    self.class.started_at = self.class.monotonic
    @app.call(env)
  ensure
    self.class.started_at = nil
  end
end
