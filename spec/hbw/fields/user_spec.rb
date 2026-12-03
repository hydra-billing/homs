describe HBW::Fields::User do
  let(:definition) do
    {
      'name'     => 'homsOrderWhatUser',
      'type'     => 'user',
      'label'    => 'Choose user',
      'nullable' => true
    }
  end

  let(:field) { HBW::Fields::Base.wrap(definition) }

  describe '#coerce' do
    it 'returns a numeric user id as a string' do
      expect(field.coerce(42)).to eq '42'
    end

    it 'returns a string user id unchanged' do
      expect(field.coerce('42')).to eq '42'
    end

    it 'returns nil for a cleared value' do
      expect(field.coerce(nil)).to be_nil
    end

    it 'returns nil for a blank value' do
      expect(field.coerce('')).to be_nil
    end

    it 'raises on an unsupported data type' do
      definition['data_type'] = 'json'

      expect { field.coerce(42) }.to raise_error(HBW::Fields::Base::UnsupportedCoercion,
                                                 'Unsupported coercion from Integer to json')
    end
  end
end
