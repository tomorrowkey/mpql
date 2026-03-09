# frozen_string_literal: true

RSpec.describe Mpql::Client do
  let(:config) do
    Mpql::Configuration.new.tap do |c|
      c.username = "test_user"
      c.secret = "test_secret"
      c.project_id = "12345"
      c.region = "us"
    end
  end

  let(:client) { described_class.new(config) }
  let(:base_url) { "https://mixpanel.com" }

  describe "#segmentation" do
    it "sends a GET request with correct params" do
      stub = stub_request(:get, "#{base_url}/api/query/segmentation")
             .with(
               query: hash_including(event: "Signed Up", from_date: "2026-03-01", to_date: "2026-03-09",
                                     project_id: "12345"),
               basic_auth: %w[test_user test_secret]
             )
             .to_return(status: 200, body: '{"data": {"values": {}}}',
                        headers: { "Content-Type" => "application/json" })

      result = client.segmentation(event: "Signed Up", from_date: "2026-03-01", to_date: "2026-03-09")
      expect(stub).to have_been_requested
      expect(result).to eq("data" => { "values" => {} })
    end

    it "passes optional parameters" do
      stub = stub_request(:get, "#{base_url}/api/query/segmentation")
             .with(query: hash_including(on: "properties.$browser", unit: "day"))
             .to_return(status: 200, body: "{}")

      client.segmentation(event: "Test", from_date: "2026-03-01", to_date: "2026-03-09", on: "properties.$browser",
                          unit: "day")
      expect(stub).to have_been_requested
    end
  end

  describe "#funnels" do
    it "sends a GET request with correct params" do
      stub = stub_request(:get, "#{base_url}/api/query/funnels")
             .with(query: hash_including(funnel_id: "999", from_date: "2026-03-01", to_date: "2026-03-09"))
             .to_return(status: 200, body: '{"data": {}}')

      result = client.funnels(funnel_id: 999, from_date: "2026-03-01", to_date: "2026-03-09")
      expect(stub).to have_been_requested
      expect(result).to eq("data" => {})
    end
  end

  describe "#retention" do
    it "sends a GET request with correct params" do
      stub = stub_request(:get, "#{base_url}/api/query/retention")
             .with(query: hash_including(from_date: "2026-03-01", to_date: "2026-03-09"))
             .to_return(status: 200, body: '{"data": {}}')

      client.retention(from_date: "2026-03-01", to_date: "2026-03-09")
      expect(stub).to have_been_requested
    end
  end

  describe "#insights" do
    it "sends a GET request with correct params" do
      stub = stub_request(:get, "#{base_url}/api/query/insights")
             .with(query: hash_including(bookmark_id: "67890"))
             .to_return(status: 200, body: '{"series": {}}')

      client.insights(bookmark_id: 67_890)
      expect(stub).to have_been_requested
    end
  end

  describe "#cohorts" do
    it "sends a POST request" do
      stub = stub_request(:post, "#{base_url}/api/query/cohorts/list")
             .with(basic_auth: %w[test_user test_secret])
             .to_return(status: 200, body: '[{"id": 1, "name": "Test"}]')

      result = client.cohorts
      expect(stub).to have_been_requested
      expect(result).to eq([{ "id" => 1, "name" => "Test" }])
    end
  end

  describe "#engage" do
    it "sends a POST request" do
      stub = stub_request(:post, "#{base_url}/api/query/engage")
             .to_return(status: 200, body: '{"results": [], "page": 0}')

      result = client.engage
      expect(stub).to have_been_requested
      expect(result).to eq("results" => [], "page" => 0)
    end

    it "passes optional parameters in request body" do
      stub = stub_request(:post, "#{base_url}/api/query/engage")
             .with(body: hash_including("where" => 'properties["$email"] == "test@example.com"'))
             .to_return(status: 200, body: '{"results": []}')

      client.engage(where: 'properties["$email"] == "test@example.com"')
      expect(stub).to have_been_requested
    end
  end

  describe "#export" do
    let(:data_base_url) { "https://data.mixpanel.com" }

    it "sends a GET request and parses JSONL response" do
      jsonl_body = [
        '{"event":"ScreenView","properties":{"time":1709000000}}',
        '{"event":"ScreenView","properties":{"time":1709000001}}'
      ].join("\n")

      stub = stub_request(:get, "#{data_base_url}/api/2.0/export")
             .with(
               query: hash_including(event: '["ScreenView"]', from_date: "2026-03-01", to_date: "2026-03-09",
                                     project_id: "12345"),
               basic_auth: %w[test_user test_secret]
             )
             .to_return(status: 200, body: jsonl_body)

      result = client.export(event: "ScreenView", from_date: "2026-03-01", to_date: "2026-03-09")
      expect(stub).to have_been_requested
      expect(result).to eq([
                             { "event" => "ScreenView", "properties" => { "time" => 1_709_000_000 } },
                             { "event" => "ScreenView", "properties" => { "time" => 1_709_000_001 } }
                           ])
    end

    it "handles empty response" do
      stub_request(:get, "#{data_base_url}/api/2.0/export")
        .with(query: hash_including(event: '["ScreenView"]'))
        .to_return(status: 200, body: "")

      result = client.export(event: "ScreenView", from_date: "2026-03-01", to_date: "2026-03-09")
      expect(result).to eq([])
    end
  end

  describe "error handling" do
    it "raises AuthenticationError on 401" do
      stub_request(:get, "#{base_url}/api/query/segmentation")
        .with(query: hash_including(event: "Test"))
        .to_return(status: 401, body: '{"error": "Unauthorized"}')

      expect do
        client.segmentation(event: "Test", from_date: "2026-03-01", to_date: "2026-03-09")
      end.to raise_error(Mpql::AuthenticationError, /401/)
    end

    it "raises AuthenticationError on 403" do
      stub_request(:get, "#{base_url}/api/query/segmentation")
        .with(query: hash_including(event: "Test"))
        .to_return(status: 403, body: '{"error": "Forbidden"}')

      expect do
        client.segmentation(event: "Test", from_date: "2026-03-01", to_date: "2026-03-09")
      end.to raise_error(Mpql::AuthenticationError, /403/)
    end

    it "raises ApiError on 500" do
      stub_request(:get, "#{base_url}/api/query/segmentation")
        .with(query: hash_including(event: "Test"))
        .to_return(status: 500, body: '{"error": "Internal Server Error"}')

      expect do
        client.segmentation(event: "Test", from_date: "2026-03-01", to_date: "2026-03-09")
      end.to raise_error(Mpql::ApiError, /500/)
    end

    it "handles non-JSON error responses" do
      stub_request(:get, "#{base_url}/api/query/segmentation")
        .with(query: hash_including(event: "Test"))
        .to_return(status: 502, body: "Bad Gateway")

      expect do
        client.segmentation(event: "Test", from_date: "2026-03-01", to_date: "2026-03-09")
      end.to raise_error(Mpql::ApiError, /502.*Bad Gateway/)
    end
  end

  describe "region support" do
    it "uses EU base URL when region is eu" do
      config.region = "eu"
      stub = stub_request(:get, "https://eu.mixpanel.com/api/query/segmentation")
             .with(query: hash_including(event: "Test"))
             .to_return(status: 200, body: "{}")

      client.segmentation(event: "Test", from_date: "2026-03-01", to_date: "2026-03-09")
      expect(stub).to have_been_requested
    end
  end
end
