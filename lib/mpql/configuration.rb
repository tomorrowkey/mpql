# frozen_string_literal: true

require "yaml"

module Mpql
  class Configuration
    REGIONS = {
      "us" => "https://mixpanel.com",
      "eu" => "https://eu.mixpanel.com",
      "in" => "https://in.mixpanel.com"
    }.freeze

    DATA_REGIONS = {
      "us" => "https://data.mixpanel.com",
      "eu" => "https://data-eu.mixpanel.com",
      "in" => "https://data-in.mixpanel.com"
    }.freeze

    attr_accessor :username, :secret, :project_id, :region

    def initialize
      @username = nil
      @secret = nil
      @project_id = nil
      @region = "us"

      load_config_file
      load_env
    end

    def base_url
      REGIONS.fetch(@region, REGIONS["us"])
    end

    def data_base_url
      DATA_REGIONS.fetch(@region, DATA_REGIONS["us"])
    end

    def validate!
      errors = []
      errors << "MIXPANEL_USERNAME is not set" unless @username
      errors << "MIXPANEL_SECRET is not set" unless @secret
      errors << "project_id is not set" unless @project_id

      raise ConfigurationError, errors.join(", ") unless errors.empty?
    end

    private

    def load_config_file
      config_path = File.expand_path("~/.mpql.yml")
      return unless File.exist?(config_path)

      config = YAML.safe_load_file(config_path, permitted_classes: [Symbol])
      return unless config.is_a?(Hash)

      @username = config["username"] || config[:username]
      @secret = config["secret"] || config[:secret]
    end

    def load_env
      @username = ENV["MIXPANEL_USERNAME"] if ENV["MIXPANEL_USERNAME"]
      @secret = ENV["MIXPANEL_SECRET"] if ENV["MIXPANEL_SECRET"]
    end
  end
end
