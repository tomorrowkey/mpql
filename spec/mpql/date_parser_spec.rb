# frozen_string_literal: true

RSpec.describe Mpql::DateParser do
  let(:today) { Date.new(2026, 3, 9) }

  before do
    allow(Date).to receive(:today).and_return(today)
  end

  describe ".parse" do
    it 'parses "today"' do
      expect(described_class.parse("today")).to eq("2026-03-09")
    end

    it 'parses "yesterday"' do
      expect(described_class.parse("yesterday")).to eq("2026-03-08")
    end

    it 'parses "7d" as 7 days ago' do
      expect(described_class.parse("7d")).to eq("2026-03-02")
    end

    it 'parses "3w" as 3 weeks ago' do
      expect(described_class.parse("3w")).to eq("2026-02-16")
    end

    it 'parses "1m" as 1 month ago' do
      expect(described_class.parse("1m")).to eq("2026-02-09")
    end

    it 'parses "3m" as 3 months ago' do
      expect(described_class.parse("3m")).to eq("2025-12-09")
    end

    it "parses yyyy-mm-dd format as-is" do
      expect(described_class.parse("2026-01-15")).to eq("2026-01-15")
    end

    it "handles leading/trailing whitespace" do
      expect(described_class.parse("  today  ")).to eq("2026-03-09")
    end

    it "is case-insensitive" do
      expect(described_class.parse("TODAY")).to eq("2026-03-09")
      expect(described_class.parse("Yesterday")).to eq("2026-03-08")
    end

    it "raises InputError for invalid format" do
      expect { described_class.parse("abc") }.to raise_error(Mpql::InputError, /Invalid date format/)
    end

    it "raises InputError for empty string" do
      expect { described_class.parse("") }.to raise_error(Mpql::InputError)
    end
  end
end
