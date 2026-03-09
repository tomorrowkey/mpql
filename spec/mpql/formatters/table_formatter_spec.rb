# frozen_string_literal: true

require "mpql/formatters/table_formatter"

RSpec.describe Mpql::Formatters::TableFormatter do
  describe "#render" do
    context "with Array of Hashes (cohorts)" do
      let(:data) do
        [
          { "id" => 1, "name" => "Active Users" },
          { "id" => 2, "name" => "New Users" }
        ]
      end

      it "renders a table with headers" do
        result = described_class.new(data).render
        expect(result).to include("id")
        expect(result).to include("name")
        expect(result).to include("Active Users")
        expect(result).to include("New Users")
        expect(result).to include("+")
        expect(result).to include("|")
      end
    end

    context "with segmentation data" do
      let(:data) do
        {
          "data" => {
            "series" => ["2026-03-01"],
            "values" => {
              "Chrome" => { "2026-03-01" => 100 }
            }
          }
        }
      end

      it "renders segment x date as a table" do
        result = described_class.new(data).render
        expect(result).to include("segment")
        expect(result).to include("Chrome")
        expect(result).to include("100")
      end
    end

    context "with generic Hash" do
      let(:data) { { "status" => "ok" } }

      it "renders key/value table" do
        result = described_class.new(data).render
        expect(result).to include("key")
        expect(result).to include("value")
        expect(result).to include("status")
        expect(result).to include("ok")
      end
    end

    context "value formatting" do
      it "renders nil as empty string" do
        data = [{ "a" => nil }]
        result = described_class.new(data).render
        expect(result).not_to include("nil")
      end

      it "serializes nested Hash as JSON" do
        data = [{ "nested" => { "a" => 1 } }]
        result = described_class.new(data).render
        expect(result).to include('{"a":1}')
      end
    end
  end
end
