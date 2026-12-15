require 'support/helpers/http_server_helper'

describe HBW::Common::API do
  include HTTPServerHelper
  include Dry::Effects::Handler.Reader(:auth_header)

  let(:requests)  { [] }
  let(:responses) { [] }
  let(:rack_app) do
    lambda do |env|
      requests << {
        method:        env['REQUEST_METHOD'],
        target:        [env['PATH_INFO'], env['QUERY_STRING']].reject(&:empty?).join('?'),
        content_type:  env['CONTENT_TYPE'],
        authorization: env['HTTP_AUTHORIZATION'],
        body:          env['rack.input'].read
      }
      status, headers, body = responses.shift || [200, {'content-type' => 'application/json'}, '{}']
      [status, headers, [body]]
    end
  end
  let(:auth) { ->(login, password) { "Basic #{login}:#{password}" } }

  def with_api
    with_http_server(rack_app) do |url|
      with_auth_header(auth) do
        yield described_class.build(url:, login: 'kermit', password: 'secret', process_keys: %w(key))
      end
    end
  end

  it 'sends array params in the query string' do
    with_api { |api| api.get('/engine/task', ids: [1, 2]) }

    expect(requests.first).to include(method: 'GET', target: '/engine/task?ids%5B%5D=1&ids%5B%5D=2')
  end

  it 'sends the Authorization header built from the login and password' do
    with_api { |api| api.get('/ping') }

    expect(requests.first[:authorization]).to eq('Basic kermit:secret')
  end

  %w(post put).each do |verb|
    it "sends a nested hash body as JSON with #{verb.upcase}" do
      with_api do |api|
        api.public_send(verb, '/engine/start', businessKey: 'ORD-1', variables: {a: {value: 'Привет', type: 'string'}})
      end

      request = requests.first

      expect(request[:method]).to eq(verb.upcase)
      expect(request[:content_type]).to eq('application/json')
      expect(JSON.parse(request[:body])).to eq(
        'businessKey' => 'ORD-1',
        'variables'   => {'a' => {'value' => 'Привет', 'type' => 'string'}}
      )
    end
  end

  it 'sends DELETE requests' do
    with_api { |api| api.delete('/engine/process-instance/1') }

    expect(requests.first).to include(method: 'DELETE', target: '/engine/process-instance/1')
  end

  it 'returns an empty body for 204 responses' do
    responses << [204, {}, '']

    response = nil
    with_api { |api| response = api.delete('/engine/process-instance/1') }

    expect(response.status).to eq(204)
    expect(response.body).to eq('')
  end

  it 'parses JSON responses with a charset into a hash with string keys' do
    responses << [200, {'content-type' => 'application/json;charset=UTF-8'}, '{"name":"Привет","nested":{"id":1}}']

    response = nil
    with_api { |api| response = api.get('/engine/task') }

    expect(response.body).to eq('name' => 'Привет', 'nested' => {'id' => 1})
  end

  it 'leaves non-JSON responses as a string' do
    responses << [200, {'content-type' => 'application/octet-stream'}, "key: value\nlist:\n  - 1\n"]

    response = nil
    with_api { |api| response = api.get('/engine/deployment/1/data') }

    expect(response.body).to be_a(String)
    expect(response.body).to eq("key: value\nlist:\n  - 1\n")
  end
end
