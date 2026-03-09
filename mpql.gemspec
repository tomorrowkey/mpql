# frozen_string_literal: true

require_relative "lib/mpql/version"

Gem::Specification.new do |spec|
  spec.name = "mpql"
  spec.version = Mpql::VERSION
  spec.authors = ["tomorrowkey"]
  spec.summary = "CLI tool for MixPanel Query API"
  spec.description = "A command-line tool to execute MixPanel Query API requests. " \
                     "Designed for both human users and AI agents."
  spec.homepage = "https://github.com/tomorrowkey/mpql"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.0.0"

  spec.files = Dir["lib/**/*", "exe/*", "LICENSE.txt", "README.md"]
  spec.bindir = "exe"
  spec.executables = ["mpql"]
  spec.require_paths = ["lib"]

  spec.add_dependency "terminal-table", "~> 3.0"
  spec.add_dependency "thor", "~> 1.3"
  spec.metadata["rubygems_mfa_required"] = "true"
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
end
