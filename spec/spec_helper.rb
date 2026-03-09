# frozen_string_literal: true

require "mpql"
require "mpql/cli"
require "webmock/rspec"

RSpec.configure do |config|
  config.before(:each) do
    Mpql.reset_configuration!
  end

  config.order = :random
  config.filter_run_when_matching :focus
end
