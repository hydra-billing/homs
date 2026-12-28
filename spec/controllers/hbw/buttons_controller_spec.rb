require 'base64'

describe 'HBW buttons', type: :request do
  let(:user)   { FactoryBot.create(:user, api_token: 'api-token-123') }
  let(:widget) { instance_double(HBW::Widget) }

  let(:auth_headers) do
    {'Authorization' => "Basic #{Base64.strict_encode64("#{user.email}:#{user.api_token}")}"}
  end

  let(:entity_params) do
    {entity_code:     '100500',
     entity_type:     'order',
     entity_class:    'odoo',
     user_identifier: user.email}
  end

  let(:autorun_params) { entity_params.merge(autorun_process_key: 'support_request') }

  before(:each) do
    allow(widget).to receive(:start_bp)
    allow(widget).to receive(:try_to_start_bp)
    allow(widget).to receive(:bp_buttons).and_return({buttons: [{bp_code: 'support_request'}], bp_running: false})
    allow_any_instance_of(HBW::ButtonsController).to receive(:widget).and_return(widget)
  end

  it 'starts an autorun process with POST' do
    post '/widget/buttons', params: autorun_params, headers: auth_headers

    expect(response).to have_http_status(:success)
    expect(response.parsed_body).to eq('buttons' => [], 'bp_running' => true)
    expect(widget).to have_received(:try_to_start_bp).with(user.email, 'support_request', '100500', :odoo, {})
    expect(widget).not_to have_received(:start_bp)
  end

  it 'starts the process of a button with POST' do
    post '/widget/buttons', params: entity_params.merge(bp_code: 'support_request'), headers: auth_headers

    expect(response).to have_http_status(:success)
    expect(widget).to have_received(:start_bp).with(user.email, 'support_request', '100500', :odoo, {})
    expect(widget).not_to have_received(:try_to_start_bp)
  end

  %i[get head].each do |method|
    it "does not start an autorun process with #{method.upcase}" do
      public_send(method, '/widget/buttons', params: autorun_params, headers: auth_headers)

      expect(response).to have_http_status(:success)
      expect(widget).not_to have_received(:try_to_start_bp)
      expect(widget).not_to have_received(:start_bp)
    end
  end

  it 'returns the buttons with GET' do
    get '/widget/buttons', params: autorun_params, headers: auth_headers

    expect(response.parsed_body).to eq('buttons' => [{'bp_code' => 'support_request'}], 'bp_running' => false)
  end

  context 'with SSO on, a session and a Bearer token in the request' do
    include Devise::Test::IntegrationHelpers

    let(:keycloak_client) { instance_double(Hydra::Keycloak::Client) }
    let(:token)           { JWT.encode({'preferred_username' => 'another.user'}, nil, 'none') }
    let(:bearer_headers)  { {'Authorization' => "Bearer #{token}"} }

    before(:each) do
      HOMS::Container.stub(:keycloak_client, keycloak_client)
      allow(Rails.application.config.app).to receive(:fetch).and_call_original
      allow(Rails.application.config.app).to receive(:fetch).with(:sso, {})
                                                            .and_return({**Rails.application.config.app.sso, enabled: true})
      sign_in user
    end

    after(:each) { HOMS::Container.unstub(:keycloak_client) }

    it 'refuses a token that is not verified: the session spares it the introspection' do
      allow(keycloak_client).to receive(:verify_token).with(token).and_return(Failure(code: :invalid_token))

      get '/widget/buttons', params: entity_params, headers: bearer_headers

      expect(response).to have_http_status(:unauthorized)
      expect(widget).not_to have_received(:bp_buttons)
    end

    it 'shows the buttons of the session user with a verified token' do
      allow(keycloak_client).to receive(:verify_token).with(token).and_return(Success(:token))

      get '/widget/buttons', params: entity_params.except(:user_identifier), headers: bearer_headers

      expect(response).to have_http_status(:success)
      expect(widget).to have_received(:bp_buttons).with('100500', 'order', :odoo, user.email)
    end
  end
end
