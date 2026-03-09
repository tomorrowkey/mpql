# frozen_string_literal: true

require "json"
require_relative "row_builder"

module Mpql
  module Formatters
    class TsvFormatter
      def initialize(data)
        @builder = RowBuilder.new(data)
      end

      def render
        lines = []
        lines << @builder.headers.join("\t") if @builder.headers
        @builder.rows.each { |row| lines << row.map { |v| format_value(v) }.join("\t") }
        lines.join("\n")
      end

      private

      def format_value(value)
        case value
        when nil
          ""
        when String
          value.gsub("\t", "\\t").gsub("\n", "\\n")
        when Hash, Array
          JSON.generate(value).gsub("\t", "\\t").gsub("\n", "\\n")
        else
          value.to_s
        end
      end
    end
  end
end
