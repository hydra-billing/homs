require 'net/http'
require 'support/helpers/http_server_helper'

describe 'Session cookies over real HTTP' do
  include HTTPServerHelper
  include Dry::Monads[:result]

  let(:keycloak_client) { double(:keycloak_client) }

  before do
    HOMS::Container.stub(:keycloak_client, keycloak_client)
    allow(keycloak_client).to receive(:authenticate!).and_return(Failure(status: 401, code: :invalid_grant))
  end

  after { HOMS::Container.unstub(:keycloak_client) }

  it 'sends the deleted session_state and the session cookie as separate Set-Cookie fields' do
    response = nil

    with_http_server(Rails.application) do |url|
      uri     = URI("#{url}/authenticate_by_keycloak?code=x")
      request = Net::HTTP::Get.new(uri)
      request['Cookie'] = 'session_state=abc'

      response = Net::HTTP.start(uri.host, uri.port) { |http| http.request(request) }
    end

    cookies = response.get_fields('set-cookie')

    expect(cookies.size).to eq(2)
    expect(cookies.grep(/\Asession_state=;/).size).to eq(1)
    expect(cookies.grep(/\A_homs_session=/).size).to eq(1)
  end
end
