describe OrdersController, type: :controller do
  render_views

  let(:user) { FactoryBot.create(:user) }
  let(:order_type) do
    FactoryBot.create(
      :order_type, :support_request,
      fields: {user: {type: 'string', label: 'User', description: 'User'}}
    )
  end

  it 'lets a custom field named "user" win over the static user column' do
    FactoryBot.create(:order, order_type:, data: {'user' => 'custom value'})
    sign_in user

    get :list, format: :json

    rows = JSON.parse(response.body)
    expect(rows.size).to eq(1)
    expect(rows.first['user']).to eq('custom value')
  end
end
