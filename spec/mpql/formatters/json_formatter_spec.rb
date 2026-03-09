# frozen_string_literal: true

require "mpql/formatters/json_formatter"

RSpec.describe Mpql::Formatters::JsonFormatter do
  let(:data) { { "key" => "value", "count" => 42 } }

  describe "#render" do
    it "returns pretty-printed JSON by default" do
      formatter = described_class.new(data)
      result = formatter.render
      expect(result).to include("\n")
      expect(JSON.parse(result)).to eq(data)
    end

    it "returns compact JSON when raw: true" do
      formatter = described_class.new(data, raw: true)
      result = formatter.render
      expect(result).not_to include("\n")
      expect(JSON.parse(result)).to eq(data)
    end

    it "handles array data" do
      array_data = [{ "id" => 1 }, { "id" => 2 }]
      formatter = described_class.new(array_data)
      expect(JSON.parse(formatter.render)).to eq(array_data)
    end
  end
end
