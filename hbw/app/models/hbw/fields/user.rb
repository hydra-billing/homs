module HBW
  module Fields
    class User < Ordinary
      self.default_data_type = :string

      def coerce(value)
        case data_type
        when :string then value.to_s.presence
        else
          fail_unsupported_coercion(value)
        end
      end

      def as_json
        json = super.dup
        json[:variables] = variables
        json
      end
    end
  end
end
