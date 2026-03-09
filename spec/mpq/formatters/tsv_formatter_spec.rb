# frozen_string_literal: true

require "mpq/formatters/tsv_formatter"

RSpec.describe Mpq::Formatters::TsvFormatter do
  describe "#render" do
    context "with Array of Hashes (cohorts)" do
      let(:data) do
        [
          { "id" => 1, "name" => "Active Users", "count" => 100 },
          { "id" => 2, "name" => "New Users", "count" => 50 }
        ]
      end

      it "renders headers and rows" do
        result = described_class.new(data).render
        lines = result.split("\n")
        expect(lines[0]).to eq("id\tname\tcount")
        expect(lines[1]).to eq("1\tActive Users\t100")
        expect(lines[2]).to eq("2\tNew Users\t50")
      end
    end

    context "with segmentation data" do
      let(:data) do
        {
          "data" => {
            "series" => ["2026-03-01", "2026-03-02"],
            "values" => {
              "Chrome" => { "2026-03-01" => 100, "2026-03-02" => 120 },
              "Firefox" => { "2026-03-01" => 50, "2026-03-02" => 60 }
            }
          }
        }
      end

      it "renders segment x date matrix" do
        result = described_class.new(data).render
        lines = result.split("\n")
        expect(lines[0]).to eq("segment\t2026-03-01\t2026-03-02")
        expect(lines[1]).to eq("Chrome\t100\t120")
        expect(lines[2]).to eq("Firefox\t50\t60")
      end
    end

    context "with engage data" do
      let(:data) do
        {
          "results" => [
            { "$distinct_id" => "user1", "$properties" => { "$email" => "a@test.com", "$name" => "Alice" } },
            { "$distinct_id" => "user2", "$properties" => { "$email" => "b@test.com", "$name" => "Bob" } }
          ],
          "page" => 0
        }
      end

      it "flattens and renders user profiles" do
        result = described_class.new(data).render
        lines = result.split("\n")
        expect(lines[0]).to include("$distinct_id")
        expect(lines[0]).to include("$properties.$email")
        expect(lines[1]).to include("user1")
        expect(lines[1]).to include("a@test.com")
      end
    end

    context "with funnel data" do
      let(:data) do
        {
          "data" => {
            "2026-03-01" => {
              "steps" => [
                { "event" => "Sign Up", "count" => 1000, "step_conv_ratio" => 1.0, "overall_conv_ratio" => 1.0 },
                { "event" => "Purchase", "count" => 100, "step_conv_ratio" => 0.1, "overall_conv_ratio" => 0.1 }
              ]
            }
          }
        }
      end

      it "renders funnel steps as rows" do
        result = described_class.new(data).render
        lines = result.split("\n")
        expect(lines[0]).to eq("date\tstep_idx\tevent\tcount\tstep_conv_ratio\toverall_conv_ratio")
        expect(lines[1]).to include("2026-03-01\t1\tSign Up\t1000")
        expect(lines[2]).to include("2026-03-01\t2\tPurchase\t100")
      end
    end

    context "with generic Hash" do
      let(:data) { { "status" => "ok", "count" => 42 } }

      it "renders as key/value pairs" do
        result = described_class.new(data).render
        lines = result.split("\n")
        expect(lines[0]).to eq("key\tvalue")
        expect(lines[1]).to eq("status\tok")
        expect(lines[2]).to eq("count\t42")
      end
    end

    context "value formatting" do
      it "escapes tabs and newlines in string values" do
        data = [{ "text" => "hello\tworld\nfoo" }]
        result = described_class.new(data).render
        lines = result.split("\n")
        expect(lines[1]).to eq("hello\\tworld\\nfoo")
      end

      it "renders nil as empty string" do
        data = [{ "a" => nil, "b" => 1 }]
        result = described_class.new(data).render
        lines = result.split("\n")
        expect(lines[1]).to eq("\t1")
      end

      it "serializes nested Hash/Array as JSON" do
        data = [{ "nested" => { "a" => 1 } }]
        result = described_class.new(data).render
        lines = result.split("\n")
        expect(lines[1]).to eq('{"a":1}')
      end
    end
  end
end
