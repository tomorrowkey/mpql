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

    private

    def get(path, params)
      @config.validate!
      params[:project_id] = @config.project_id
      uri = build_uri(path, params)
      request = Net::HTTP::Get.new(uri)
      execute(uri, request)
    end

    def post(path, params)
      @config.validate!
      params[:project_id] = @config.project_id
      uri = build_uri(path)
      request = Net::HTTP::Post.new(uri)
      request.set_form_data(params)
      execute(uri, request)
    end

    def execute(uri, request)
      request.basic_auth(@config.username, @config.secret)

      response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
        http.request(request)
      end

      handle_response(response)
    end

    def handle_response(response)
      case response.code.to_i
      when 200
        JSON.parse(response.body)
      when 401, 403
        raise AuthenticationError, build_error_message(response)
      else
        raise ApiError, build_error_message(response)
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

    def build_uri(path, params = {})
      uri = URI("#{@config.base_url}#{path}")
      uri.query = URI.encode_www_form(params.compact) unless params.empty?
      uri
    end
  end
end
