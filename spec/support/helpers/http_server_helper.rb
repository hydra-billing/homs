require 'puma'
require 'puma/server'

module HTTPServerHelper
  # Runs the rack app on a free local port and yields its base URL.
  def with_http_server(rack_app)
    server = Puma::Server.new(rack_app)
    server.add_tcp_listener('127.0.0.1', 0)
    port = server.connected_ports.first
    server.run

    yield "http://127.0.0.1:#{port}"
  ensure
    server&.stop(true)
  end
end
