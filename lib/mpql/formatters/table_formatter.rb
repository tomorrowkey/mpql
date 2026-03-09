# frozen_string_literal: true

require "json"
require "terminal-table"
require_relative "row_builder"

module Mpql
  module Formatters
    class TableFormatter
      def initialize(data)
        @builder = RowBuilder.new(data)
      end

      def render
        table = Terminal::Table.new(
          headings: @builder.headers,
          rows: @builder.rows.map { |row| row.map { |v| format_value(v) } }
        )
        table.to_s
      end

      private

      def format_value(value)
        case value
        when nil
          ""
        when Hash, Array
          JSON.generate(value)
        else
          value.to_s
        end
      end
    end
  end
end
