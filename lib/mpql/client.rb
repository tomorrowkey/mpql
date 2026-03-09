# frozen_string_literal: true

require "net/http"
require "uri"
require "json"

module Mpql
  class Client
    def initialize(config = Mpql.configuration)
      @config = config
    end

    def segmentation(event:, from_date:, to_date:, **options)
      params = { event: event, from_date: from_date, to_date: to_date }.merge(options)
      get("/api/query/segmentation", params)
    end

    def funnels(funnel_id:, from_date:, to_date:, **options)
      params = { funnel_id: funnel_id, from_date: from_date, to_date: to_date }.merge(options)
      get("/api/query/funnels", params)
    end

    def retention(from_date:, to_date:, **options)
      params = { from_date: from_date, to_date: to_date }.merge(options)
      get("/api/query/retention", params)
    end

    def insights(bookmark_id:, **options)
      params = { bookmark_id: bookmark_id }.merge(options)
      get("/api/query/insights", params)
    end

    def cohorts(**options)
      post("/api/query/cohorts/list", options)
    end

    def engage(**options)
      post("/api/query/engage", options)
    end

    def export(from_date:, to_date:, event:, **options)
      params = { from_date: from_date, to_date: to_date, event: JSON.generate([event]) }.merge(options)
      get_jsonl("/api/2.0/export", params)
    end

    private

    def get(path, params)
      @config.validate!
      params[:project_id] = @config.project_id
      uri = build_uri(path, params)
      request = Net::HTTP::Get.new(uri)
      execute(uri, request)
    end

    def get_jsonl(path, params)
      @config.validate!
      params[:project_id] = @config.project_id
      uri = build_uri(path, params, base_url: @config.data_base_url)
      request = Net::HTTP::Get.new(uri)
      execute(uri, request, jsonl: true)
    end

    def post(path, params)
      @config.validate!
      params[:project_id] = @config.project_id
      uri = build_uri(path)
      request = Net::HTTP::Post.new(uri)
      request.set_form_data(params)
      execute(uri, request)
    end

    def execute(uri, request, jsonl: false)
      request.basic_auth(@config.username, @config.secret)

      response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
        http.request(request)
      end

      handle_response(response, jsonl: jsonl)
    end

    def handle_response(response, jsonl: false)
      case response.code.to_i
      when 200
        if jsonl
          parse_jsonl(response.body)
        else
          JSON.parse(response.body)
        end
      when 401, 403
        raise AuthenticationError, build_error_message(response)
      else
        raise ApiError, build_error_message(response)
      end
    end

    def parse_jsonl(body)
      body.each_line.filter_map do |line|
        line = line.strip
        next if line.empty?

        JSON.parse(line)
      end
    end

    def build_error_message(response)
      body = begin
        JSON.parse(response.body)
      rescue JSON::ParserError
        { "error" => response.body }
      end

      message = body["error"] || body["message"] || response.body
      "HTTP #{response.code}: #{message}"
    end

    def build_uri(path, params = {}, base_url: @config.base_url)
      uri = URI("#{base_url}#{path}")
      uri.query = URI.encode_www_form(params.compact) unless params.empty?
      uri
    end
  end
end
