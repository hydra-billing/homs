describe 'HBW buttons', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)   { FactoryBot.create(:user) }
  let(:widget) { instance_double(HBW::Widget) }

  let(:entity_params) do
    {entity_code:  '100500',
     entity_type:  'order',
     entity_class: 'odoo'}
  end

  context 'with SSO on, a session and a Bearer token in the request' do
    let(:keycloak_client) { instance_double(Hydra::Keycloak::Client) }
    let(:token)           { JWT.encode({'preferred_username' => 'another.user'}, nil, 'none') }
    let(:bearer_headers)  { {'Authorization' => "Bearer #{token}"} }

    before(:each) do
      allow(widget).to receive(:bp_buttons).and_return({buttons: [{bp_code: 'support_request'}], bp_running: false})
      allow_any_instance_of(HBW::ButtonsController).to receive(:widget).and_return(widget)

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

      get '/widget/buttons', params: entity_params, headers: bearer_headers

      expect(response).to have_http_status(:success)
      expect(widget).to have_received(:bp_buttons).with('100500', 'order', :odoo, user.email)
    end
  end
end
