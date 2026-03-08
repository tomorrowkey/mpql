# frozen_string_literal: true

require_relative "mpq/version"

module Mpq
  class Error < StandardError; end
  class AuthenticationError < Error; end
  class ApiError < Error; end
  class ConfigurationError < Error; end
  class InputError < Error; end

  autoload :Configuration, "mpq/configuration"
  autoload :Client, "mpq/client"
  autoload :DateParser, "mpq/date_parser"

  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def reset_configuration!
      @configuration = nil
    end
  end
end
