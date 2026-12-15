require 'puma'
require 'puma/configuration'

RSpec.describe 'config/puma/production.rb' do
  def load_options(env = {})
    clean = ENV.to_h.reject { |key, _| key.start_with?('HOMS_PUMA_', 'HOMS_UNICORN_') }
    stub_const('ENV', clean.merge(env))
    Puma::Configuration.new({config_files: [Rails.root.join('config/puma/production.rb').to_s]}, {}, ENV).tap(&:clamp).options
  end

  it 'uses the defaults' do
    options = load_options

    expect(options[:workers]).to eq(8)
    expect(options[:min_threads]).to eq(1)
    expect(options[:max_threads]).to eq(1)
    expect(options[:queue_requests]).to be(false)
  end

  it 'reads the former unicorn variable' do
    expect(load_options('HOMS_UNICORN_WORKERS' => '3')[:workers]).to eq(3)
  end

  it 'prefers the puma variable' do
    expect(load_options('HOMS_PUMA_WORKERS' => '2', 'HOMS_UNICORN_WORKERS' => '3')[:workers]).to eq(2)
  end

  it 'treats a blank puma variable as unset' do
    expect(load_options('HOMS_PUMA_WORKERS' => '', 'HOMS_UNICORN_WORKERS' => '3')[:workers]).to eq(3)
  end

  it 'parses numbers in base 10' do
    expect(load_options('HOMS_PUMA_WORKERS' => '08')[:workers]).to eq(8)
  end

  it 'refuses zero workers' do
    expect { load_options('HOMS_PUMA_WORKERS' => '0') }
      .to raise_error(ArgumentError, %r{HOMS_PUMA_WORKERS / HOMS_UNICORN_WORKERS must be a whole number >= 1, got "0"})
  end

  it 'refuses a zero timeout' do
    expect { load_options('HOMS_PUMA_TIMEOUT' => '0') }.to raise_error(ArgumentError, /HOMS_PUMA_TIMEOUT/)
  end

  it 'refuses a non-number' do
    expect { load_options('HOMS_UNICORN_MEMORY_LIMIT_MB' => 'abc') }.to raise_error(ArgumentError, /MEMORY_LIMIT_MB.*"abc"/)
  end
end
