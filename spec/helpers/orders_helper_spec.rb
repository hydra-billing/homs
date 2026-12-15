describe OrdersHelper, type: :helper do
  describe '#prettify_json' do
    it 'returns a JSON value with a duplicate key as is' do
      value = '{"a":1,"a":2}'

      expect(helper.prettify_json(value)).to eq(value)
    end

    it 'returns a JSON value with a comment as is' do
      value = '{"a":1 /* comment */}'

      expect(helper.prettify_json(value)).to eq(value)
    end
  end
end
