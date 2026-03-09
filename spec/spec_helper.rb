# frozen_string_literal: true

require "mpq"
require "mpq/cli"
require "webmock/rspec"

RSpec.configure do |config|
  config.before(:each) do
    Mpq.reset_configuration!
  end

  config.order = :random
  config.filter_run_when_matching :focus
end
