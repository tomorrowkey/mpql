# frozen_string_literal: true

require "json"

module Mpql
  module Formatters
    class JsonFormatter
      def initialize(data, raw: false)
        @data = data
        @raw = raw
      end

      def render
        if @raw
          JSON.generate(@data)
        else
          JSON.pretty_generate(@data)
        end
      end
    end
  end
end
