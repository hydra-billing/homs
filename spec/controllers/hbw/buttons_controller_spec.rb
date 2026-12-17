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
end
