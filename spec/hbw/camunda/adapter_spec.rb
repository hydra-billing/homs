describe HBW::Camunda::Adapter do
  subject(:adapter) { described_class.new(api: double(:api), config: HBW::Widget.config) }

  let(:user) { Struct.new(:id, :email).new(7, 'user@example.com') }

  def sent_variables(initial_variables)
    JSON.parse(adapter.get_variables(user, 'order', 'ORD-1', initial_variables).to_json)
  end

  def controller_params(hash)
    ActionController::Parameters.new(initial_variables: hash).require(:initial_variables).permit!.to_h
  end

  it 'uses defaults when no initial variables are given' do
    expect(sent_variables({})).to eq(
      'initiator'      => {'value' => 7, 'type' => 'string'},
      'initiatorEmail' => {'value' => 'user@example.com', 'type' => 'string'},
      'homsOrderCode'  => {'value' => 'ORD-1', 'type' => 'string'}
    )
  end

  it 'lets the caller override the initiator and keeps other defaults' do
    variables = sent_variables(controller_params('initiator' => {'value' => 'caller', 'type' => 'string'}))

    expect(variables['initiator']).to eq('value' => 'caller', 'type' => 'string')
    expect(variables['initiatorEmail']).to eq('value' => 'user@example.com', 'type' => 'string')
    expect(variables['homsOrderCode']).to eq('value' => 'ORD-1', 'type' => 'string')
  end
end
