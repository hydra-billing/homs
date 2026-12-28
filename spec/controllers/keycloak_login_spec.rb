describe 'Login through Keycloak', type: :request do
  let(:keycloak_client) { instance_double(Hydra::Keycloak::Client) }
  let(:auth_url)        { 'http://www.example.com/auth?state=started' }

  before do
    HOMS::Container.stub(:keycloak_client, keycloak_client)

    allow(keycloak_client).to receive(:auth_url).and_return(Success(url: auth_url, state: 'started'))
    allow(keycloak_client).to receive(:authenticate!).and_return(Failure(code: :invalid_state))
  end

  after { HOMS::Container.unstub(:keycloak_client) }

  it 'expects the state of the login this browser started in the callback' do
    get '/redirect_to_keycloak'

    expect(response).to redirect_to(auth_url)

    get '/authenticate_by_keycloak', params: {code: 'auth-code', state: 'started'}

    expect(keycloak_client).to have_received(:authenticate!)
      .with('auth-code', state: 'started', expected_state: 'started')
  end

  it 'expects the state in one callback only' do
    get '/redirect_to_keycloak'
    get '/authenticate_by_keycloak', params: {code: 'auth-code', state: 'started'}
    get '/authenticate_by_keycloak', params: {code: 'auth-code', state: 'started'}

    expect(keycloak_client).to have_received(:authenticate!)
      .with('auth-code', state: 'started', expected_state: nil)
  end

  it 'refuses the callback of a login this browser did not start' do
    get '/authenticate_by_keycloak', params: {code: 'auth-code', state: 'foreign'}

    expect(keycloak_client).to have_received(:authenticate!)
      .with('auth-code', state: 'foreign', expected_state: nil)
    expect(response).to redirect_to(new_user_session_url)
    expect(flash[:error]).to eq('Failed to confirm the SSO login attempt, please log in again')
  end

  it 'keeps the state in a cookie that the browser sends with the redirect from Keycloak' do
    get '/redirect_to_keycloak'

    session_cookie = Array(response.headers['set-cookie']).grep(/\A_homs_session=/).first

    expect(session_cookie).to match(/samesite=lax/i)
  end

  it 'returns to the login page when the login cannot be started' do
    allow(keycloak_client).to receive(:auth_url).and_return(Failure(code: :redis_unavailable))

    get '/redirect_to_keycloak'

    expect(response).to redirect_to(new_user_session_url)
    expect(flash[:error]).to eq('Error accessing redis during authentication')
  end
end
