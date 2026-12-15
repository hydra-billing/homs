require_relative '../../lib/request_watchdog'

# Settings: HOMS_PUMA_* first, then the former HOMS_UNICORN_* names; blank values count as unset.
# Like unicorn, refuse values below 1: 0 would kill every request at once (timeout) or leave puma in single mode.
setting = lambda do |name, default|
  names = ["HOMS_PUMA_#{name}", "HOMS_UNICORN_#{name}"]
  value = ENV.values_at(*names).find { |v| !v.to_s.strip.empty? }
  next default if value.nil?

  number = Integer(value.strip, 10, exception: false)
  raise ArgumentError, "#{names.join(' / ')} must be a whole number >= 1, got #{value.inspect}" if number.nil? || number < 1

  number
end
workers_count   = setting.('WORKERS', 8)
request_timeout = setting.('TIMEOUT', 30)
memory_limit    = setting.('MEMORY_LIMIT_MB', 450)

bind 'tcp://0.0.0.0:3000?backlog=2048'
workers workers_count
threads 1, 1
# A busy worker must not accept connections: they wait in the shared backlog for a free worker
# (needs puma >= 8.1.0; this also turns keep-alive off, as with unicorn)
queue_requests false
silence_single_worker_warning
preload_app!

before_fork { ActiveRecord::Base.connection_handler.clear_all_connections! }

# The per-request timeout. puma's default worker_timeout (60 s) stays: it catches a worker so stuck
# that even the watchdog thread cannot run.
before_worker_boot { RequestWatchdog.start(request_timeout) }

# Runs when the worker is idle after a request; restarts workers that use too much memory
out_of_band do
  rss = File.read('/proc/self/status')[/^VmRSS:\s+(\d+)/, 1].to_i / 1024
  if rss > memory_limit
    warn "[#{Process.pid}] ! Restarting worker: it uses #{rss} MB of memory, the limit is #{memory_limit} MB"
    Process.kill(:TERM, Process.pid) # graceful: the master boots a replacement
  end
end
