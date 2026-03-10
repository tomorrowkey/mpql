# frozen_string_literal: true

RSpec.describe Mpql::CLI do
  let(:client) { instance_double(Mpql::Client) }
  let(:segmentation_response) do
    {
      "data" => {
        "series" => ["2026-03-01"],
        "values" => { "Chrome" => { "2026-03-01" => 100 } }
      }
    }
  end

  before do
    allow(Mpql::Client).to receive(:new).and_return(client)
    config = Mpql.configuration
    config.username = "test_user"
    config.secret = "test_secret"
  end

  def run_cli(*args)
    args = args + ["--project-id", "12345"] unless args.include?("--project-id")
    output = StringIO.new
    $stdout = output
    begin
      described_class.start(args)
    rescue SystemExit
      # Thor calls exit on errors
    ensure
      $stdout = STDOUT
    end
    output.string
  end

  describe "segmentation" do
    before do
      allow(client).to receive(:segmentation).and_return(segmentation_response)
      allow(Date).to receive(:today).and_return(Date.new(2026, 3, 9))
    end

    it "outputs JSON by default" do
      result = run_cli("segmentation", "--event", "Test", "--from", "7d", "--to", "today")
      parsed = JSON.parse(result)
      expect(parsed).to eq(segmentation_response)
    end

    it "outputs TSV with --format tsv" do
      result = run_cli("segmentation", "--event", "Test", "--from", "7d", "--to", "today", "--format", "tsv")
      expect(result).to include("segment\t2026-03-01")
      expect(result).to include("Chrome\t100")
    end

    it "outputs table with --format table" do
      result = run_cli("segmentation", "--event", "Test", "--from", "7d", "--to", "today", "--format", "table")
      expect(result).to include("segment")
      expect(result).to include("Chrome")
      expect(result).to include("|")
    end

    it "outputs raw JSON with --raw" do
      result = run_cli("segmentation", "--event", "Test", "--from", "7d", "--to", "today", "--raw")
      expect(result.strip).not_to include("\n")
      expect(JSON.parse(result)).to eq(segmentation_response)
    end

    it "passes date and options to client" do
      expect(client).to receive(:segmentation).with(
        event: "Test",
        from_date: "2026-03-02",
        to_date: "2026-03-09",
        on: "properties.$browser"
      ).and_return(segmentation_response)

      run_cli("segmentation", "--event", "Test", "--from", "7d", "--to", "today", "--on", "properties.$browser")
    end
  end

  describe "funnels" do
    it "calls client.funnels with correct params" do
      allow(Date).to receive(:today).and_return(Date.new(2026, 3, 9))
      expect(client).to receive(:funnels).with(
        funnel_id: 999,
        from_date: "2026-03-02",
        to_date: "2026-03-09"
      ).and_return({ "data" => {} })

      run_cli("funnels", "--funnel-id", "999", "--from", "7d", "--to", "today")
    end
  end

  describe "retention" do
    it "calls client.retention with correct params" do
      allow(Date).to receive(:today).and_return(Date.new(2026, 3, 9))
      expect(client).to receive(:retention).with(
        from_date: "2026-02-07",
        to_date: "2026-03-09"
      ).and_return({ "data" => {} })

      run_cli("retention", "--from", "30d", "--to", "today")
    end
  end

  describe "insights" do
    it "calls client.insights with bookmark_id" do
      expect(client).to receive(:insights).with(
        bookmark_id: 67_890
      ).and_return({ "series" => {} })

      run_cli("insights", "--bookmark-id", "67890")
    end
  end

  describe "cohorts" do
    it "calls client.cohorts and outputs result" do
      cohort_data = [{ "id" => 1, "name" => "Test Cohort" }]
      expect(client).to receive(:cohorts).and_return(cohort_data)

      result = run_cli("cohorts")
      expect(JSON.parse(result)).to eq(cohort_data)
    end
  end

  describe "engage" do
    it "calls client.engage with optional params" do
      expect(client).to receive(:engage).with(
        where: 'properties["$email"] == "test@example.com"'
      ).and_return({ "results" => [] })

      run_cli("engage", "--where", 'properties["$email"] == "test@example.com"')
    end

    it "passes single distinct_id directly" do
      expect(client).to receive(:engage).with(
        distinct_id: "user123"
      ).and_return({ "results" => [] })

      run_cli("engage", "--distinct-id", "user123")
    end

    it "converts multiple distinct_ids to where clause" do
      expect(client).to receive(:engage).with(
        where: 'properties["$distinct_id"] == "user123" or properties["$distinct_id"] == "user456"'
      ).and_return({ "results" => [] })

      run_cli("engage", "--distinct-id", "user123", "user456")
    end

    it "combines multiple distinct_ids with existing where clause" do
      expect(client).to receive(:engage).with(
        where: '(properties["$email"] == "test@example.com") and (properties["$distinct_id"] == "user123" or properties["$distinct_id"] == "user456")'
      ).and_return({ "results" => [] })

      run_cli("engage", "--where", 'properties["$email"] == "test@example.com"', "--distinct-id", "user123", "user456")
    end
  end

  describe "export" do
    it "calls client.export with correct params" do
      allow(Date).to receive(:today).and_return(Date.new(2026, 3, 9))
      export_data = [
        { "event" => "ScreenView", "properties" => { "time" => 1_709_000_000 } }
      ]
      expect(client).to receive(:export).with(
        event: "ScreenView",
        from_date: "2026-03-02",
        to_date: "2026-03-09"
      ).and_return(export_data)

      result = run_cli("export", "--event", "ScreenView", "--from", "7d", "--to", "today")
      expect(JSON.parse(result)).to eq(export_data)
    end
  end

  describe "version" do
    it "outputs the version" do
      result = run_cli("version")
      expect(result.strip).to eq(Mpql::VERSION)
    end
  end

  describe "--region override" do
    it "overrides region in configuration" do
      allow(client).to receive(:cohorts).and_return([])

      run_cli("cohorts", "--region", "eu")
      expect(Mpql.configuration.region).to eq("eu")
    end
  end

  describe "--project-id" do
    it "sets project_id in configuration" do
      allow(client).to receive(:cohorts).and_return([])

      run_cli("cohorts", "--project-id", "99999")
      expect(Mpql.configuration.project_id).to eq("99999")
    end
  end

  describe "error handling" do
    it "outputs JSON error on AuthenticationError" do
      allow(client).to receive(:cohorts).and_raise(Mpql::AuthenticationError, "HTTP 401: Unauthorized")

      result = run_cli("cohorts")
      parsed = JSON.parse(result)
      expect(parsed["error"]).to eq("Mpql::AuthenticationError")
      expect(parsed["message"]).to include("401")
    end

    it "outputs JSON error on ApiError" do
      allow(client).to receive(:cohorts).and_raise(Mpql::ApiError, "HTTP 500: Internal Server Error")

      result = run_cli("cohorts")
      parsed = JSON.parse(result)
      expect(parsed["error"]).to eq("Mpql::ApiError")
    end
  end
end
