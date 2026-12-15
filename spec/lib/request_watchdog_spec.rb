require 'request_watchdog'

RSpec.describe RequestWatchdog do
  after { described_class.started_at = nil }

  describe '#call' do
    it 'sets started_at while the app runs and resets it afterwards' do
      seen = :unset
      app = lambda do |_env|
        seen = described_class.started_at
        [200, {}, ['ok']]
      end

      expect(described_class.new(app).call({})).to eq([200, {}, ['ok']])
      expect(seen).to be_a(Float)
      expect(described_class.started_at).to be_nil
    end

    it 'resets started_at when the app raises' do
      app = ->(_env) { raise 'boom' }

      expect { described_class.new(app).call({}) }.to raise_error('boom')
      expect(described_class.started_at).to be_nil
    end
  end

  describe '.expired?' do
    it 'is false when no request is running' do
      expect(described_class.expired?(30, 1_000_000)).to be(false)
    end

    it 'is false before the timeout' do
      described_class.started_at = 100.0

      expect(described_class.expired?(30, 130.0)).to be(false)
    end

    it 'is true after the timeout' do
      described_class.started_at = 100.0

      expect(described_class.expired?(30, 130.5)).to be(true)
    end

    it 'uses the monotonic clock by default' do
      described_class.started_at = described_class.monotonic - 31

      expect(described_class.expired?(30)).to be(true)
    end
  end

  describe '.start' do
    let(:kills) { Queue.new }
    let(:threads) { [] }

    before { allow(Process).to receive(:kill) { |*args| kills << args } }

    after do
      threads.each do |thread|
        thread.kill
        thread.join
      end
    end

    it 'kills the process when a request has run longer than the timeout' do
      described_class.started_at = described_class.monotonic - 10
      threads << described_class.start(1)

      Timeout.timeout(3) { expect(kills.pop).to eq([:KILL, Process.pid]) }
    end

    it 'does not kill the process when no request is running' do
      described_class.started_at = nil
      threads << described_class.start(1)
      sleep 1.5

      expect(kills).to be_empty
    end
  end
end
