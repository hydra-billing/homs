require 'support/helpers/http_server_helper'

describe Imprint::API do
  include HTTPServerHelper

  let(:requests)  { [] }
  let(:responses) { [] }
  let(:rack_app) do
    lambda do |env|
      requests << {
        method:       env['REQUEST_METHOD'],
        content_type: env['CONTENT_TYPE'],
        version:      env['HTTP_X_IMPRINT_API_VERSION'],
        token:        env['HTTP_X_IMPRINT_API_TOKEN'],
        accept:       env['HTTP_ACCEPT'],
        body:         env['rack.input'].read
      }
      status, headers, body = responses.shift || [200, {'content-type' => 'application/json'}, '{}']
      [status, headers, [body]]
    end
  end

  around do |example|
    original = described_class.config
    example.run
  ensure
    described_class.config = original
  end

  def configure(base_url)
    described_class.config = {base_url:, api_version: '2', auth_token: 'secret-token'}
  end

  it 'sends the Imprint headers' do
    with_http_server(rack_app) do |url|
      configure(url)
      described_class.build.post('/print', {a: 1})
    end

    expect(requests.first).to include(
      method:       'POST',
      version:      '2',
      token:        'secret-token',
      accept:       'application/json',
      content_type: 'application/json'
    )
  end

  it 'serializes ActiveSupport::TimeWithZone values' do
    time = Time.utc(2024, 5, 6, 7, 8, 9, 123_456).in_time_zone('Moscow')
    expect(time).to be_a(ActiveSupport::TimeWithZone)

    with_http_server(rack_app) do |url|
      configure(url)
      described_class.build.post('/print', {at: time})
    end

    expect(JSON.parse(requests.first[:body])).to eq('at' => '2024-05-06 10:08:09 +0300')
  end

  it 'returns binary responses with their headers' do
    responses << [200, {'content-type' => 'application/pdf', 'content-disposition' => 'attachment; filename="a.pdf"'}, "%PDF\xFF".b]

    response = nil
    with_http_server(rack_app) do |url|
      configure(url)
      response = described_class.build.post('/print', {})
    end

    expect(response.body.b).to eq("%PDF\xFF".b)
    expect(response.headers[:content_type]).to eq('application/pdf')
    expect(response.headers[:content_disposition]).to eq('attachment; filename="a.pdf"')
  end

  it 'returns nil when the server is unreachable' do
    configure('http://127.0.0.1:1/')

    expect(described_class.build.post('/print', {})).to be_nil
  end
end
