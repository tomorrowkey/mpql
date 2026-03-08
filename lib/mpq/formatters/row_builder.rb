# frozen_string_literal: true

module Mpq
  module Formatters
    class RowBuilder
      attr_reader :headers, :rows

      def initialize(data)
        @headers, @rows = build_table(data)
      end

      private

      def build_table(data)
        case data
        when Array
          build_from_array(data)
        when Hash
          build_from_hash(data)
        else
          [nil, [[data]]]
        end
      end

      def build_from_array(data)
        return [nil, []] if data.empty?

        if data.all? { |item| item.is_a?(Hash) }
          headers = data.flat_map(&:keys).uniq
          rows = data.map { |item| headers.map { |h| item[h] } }
          [headers, rows]
        else
          [nil, data.map { |item| [item] }]
        end
      end

      def build_from_hash(data)
        if segmentation_data?(data)
          build_from_segmentation(data)
        elsif engage_data?(data)
          build_from_engage(data)
        elsif funnel_data?(data)
          build_from_funnel(data)
        elsif retention_data?(data)
          build_from_retention(data)
        else
          build_from_flat_hash(data)
        end
      end

      def segmentation_data?(data)
        data.key?("data") &&
          data["data"].is_a?(Hash) &&
          data["data"].key?("values") &&
          data["data"].key?("series")
      end

      def build_from_segmentation(data)
        series = data["data"]["series"]
        values = data["data"]["values"]
        headers = ["segment"] + series
        rows = values.map do |segment, date_values|
          [segment] + series.map { |date| date_values[date] }
        end
        [headers, rows]
      end

      def engage_data?(data)
        data.key?("results") && data["results"].is_a?(Array)
      end

      def build_from_engage(data)
        results = data["results"]
        return [nil, []] if results.empty?

        rows = results.map { |r| flatten_hash(r) }
        headers = rows.flat_map(&:keys).uniq
        table_rows = rows.map { |r| headers.map { |h| r[h] } }
        [headers, table_rows]
      end

      def funnel_data?(data)
        data.key?("data") &&
          data["data"].is_a?(Hash) &&
          data["data"].values.any? { |v| v.is_a?(Hash) && v.key?("steps") }
      end

      def build_from_funnel(data)
        headers = %w[date step_idx event count step_conv_ratio overall_conv_ratio]
        rows = []
        data["data"].each do |date, date_data|
          next unless date_data.is_a?(Hash) && date_data["steps"].is_a?(Array)

          date_data["steps"].each_with_index do |step, idx|
            rows << [
              date,
              idx + 1,
              step["event"],
              step["count"],
              step["step_conv_ratio"],
              step["overall_conv_ratio"]
            ]
          end
        end
        [headers, rows]
      end

      def retention_data?(data)
        data.key?("data") &&
          data["data"].is_a?(Hash) &&
          !data["data"].key?("series")
      end

      def build_from_retention(data)
        build_from_flat_hash(data)
      end

      def build_from_flat_hash(data)
        flat = flatten_hash(data)
        headers = %w[key value]
        rows = flat.map { |k, v| [k, v] }
        [headers, rows]
      end

      def flatten_hash(hash, prefix = nil)
        hash.each_with_object({}) do |(key, value), result|
          full_key = prefix ? "#{prefix}.#{key}" : key.to_s
          case value
          when Hash
            result.merge!(flatten_hash(value, full_key))
          when Array
            if value.all? { |v| v.is_a?(Hash) }
              value.each_with_index do |item, i|
                result.merge!(flatten_hash(item, "#{full_key}.#{i}"))
              end
            else
              result[full_key] = value
            end
          else
            result[full_key] = value
          end
        end
      end
    end
  end
end
