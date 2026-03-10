# frozen_string_literal: true

require "thor"
require "json"
require_relative "formatters/json_formatter"
require_relative "formatters/tsv_formatter"
require_relative "formatters/table_formatter"

module Mpql
  class CLI < Thor
    # Exit with non-zero status on errors
    def self.exit_on_failure?
      true
    end

    class_option :format, type: :string, default: "json", enum: %w[json tsv table],
                          desc: "Output format (json, tsv, table)"
    class_option :raw, type: :boolean, default: false,
                       desc: "Output raw JSON without pretty-printing"
    class_option :region, type: :string, enum: %w[us eu in],
                          desc: "MixPanel region (us, eu, in)"
    class_option :project_id, type: :string,
                              desc: "MixPanel project ID"

    desc "segmentation", "Query segmentation data for an event"
    long_desc <<~LONGDESC
      Query segmentation data for a specific event, segmented by a property.

      Examples:

        mpql segmentation --project-id 123456 --event "Signed Up" --from 7d --to today

        mpql segmentation --project-id 123456 --event "Page View" --from 2026-03-01 --to 2026-03-09 --on "properties.$browser" --unit day

        mpql segmentation --project-id 123456 --event "Purchase" --from 1m --to today --type unique --format tsv

      Date formats: yyyy-mm-dd, today, yesterday, Nd (days ago), Nw (weeks ago), Nm (months ago)
    LONGDESC
    option :event, type: :string, required: true, desc: "Event name"
    option :from, type: :string, required: true, desc: "Start date"
    option :to, type: :string, required: true, desc: "End date"
    option :on, type: :string, desc: "Property expression to segment by"
    option :unit, type: :string, enum: %w[minute hour day month], desc: "Time unit"
    option :where, type: :string, desc: "Filter expression"
    option :type, type: :string, enum: %w[general unique average], desc: "Analysis type"
    option :limit, type: :numeric, desc: "Max number of property values to return"
    def segmentation
      result = client.segmentation(
        event: options[:event],
        from_date: parse_date(options[:from]),
        to_date: parse_date(options[:to]),
        **optional_params(:on, :unit, :where, :type, :limit)
      )
      output(result)
    rescue Mpql::Error => e
      error_exit(e)
    end

    desc "funnels", "Query funnel analysis data"
    long_desc <<~LONGDESC
      Query data for a saved funnel.

      Examples:

        mpql funnels --project-id 123456 --funnel-id 12345 --from 7d --to today

        mpql funnels --project-id 123456 --funnel-id 12345 --from 2026-03-01 --to 2026-03-09 --on "properties.$os"
    LONGDESC
    option :funnel_id, type: :numeric, required: true, desc: "Funnel ID"
    option :from, type: :string, required: true, desc: "Start date"
    option :to, type: :string, required: true, desc: "End date"
    option :on, type: :string, desc: "Property expression to segment by"
    option :where, type: :string, desc: "Filter expression"
    option :limit, type: :numeric, desc: "Max number of property values to return"
    def funnels
      result = client.funnels(
        funnel_id: options[:funnel_id],
        from_date: parse_date(options[:from]),
        to_date: parse_date(options[:to]),
        **optional_params(:on, :where, :limit)
      )
      output(result)
    rescue Mpql::Error => e
      error_exit(e)
    end

    desc "retention", "Query retention analysis data"
    long_desc <<~LONGDESC
      Query retention analysis data.

      Examples:

        mpql retention --project-id 123456 --from 30d --to today

        mpql retention --project-id 123456 --from 2026-02-01 --to 2026-03-09 --born-event "Signed Up" --event "Login"
    LONGDESC
    option :from, type: :string, required: true, desc: "Start date"
    option :to, type: :string, required: true, desc: "End date"
    option :born_event, type: :string, desc: "Birth event name"
    option :event, type: :string, desc: "Return event name"
    option :retention_type, type: :string, enum: %w[birth compounded], desc: "Retention type"
    option :on, type: :string, desc: "Property expression to segment by"
    option :unit, type: :string, enum: %w[day week month], desc: "Bucket unit"
    option :interval, type: :numeric, desc: "Bucket interval"
    def retention
      result = client.retention(
        from_date: parse_date(options[:from]),
        to_date: parse_date(options[:to]),
        **optional_params(:born_event, :event, :retention_type, :on, :unit, :interval)
      )
      output(result)
    rescue Mpql::Error => e
      error_exit(e)
    end

    desc "insights", "Query a saved Insights report"
    long_desc <<~LONGDESC
      Query data from a saved Insights report by its bookmark ID.

      Examples:

        mpql insights --project-id 123456 --bookmark-id 67890
    LONGDESC
    option :bookmark_id, type: :numeric, required: true, desc: "Insights report bookmark ID"
    def insights
      result = client.insights(
        bookmark_id: options[:bookmark_id],
        **optional_params
      )
      output(result)
    rescue Mpql::Error => e
      error_exit(e)
    end

    desc "cohorts", "List saved cohorts"
    long_desc <<~LONGDESC
      List all saved cohorts in the project.

      Examples:

        mpql cohorts --project-id 123456

        mpql cohorts --project-id 123456 --format table
    LONGDESC
    def cohorts
      result = client.cohorts(**optional_params)
      output(result)
    rescue Mpql::Error => e
      error_exit(e)
    end

    desc "engage", "Query user profiles"
    long_desc <<~LONGDESC
      Query user profiles using filter expressions.

      Examples:

        mpql engage --project-id 123456

        mpql engage --project-id 123456 --where 'properties["$email"] == "test@example.com"'

        mpql engage --project-id 123456 --distinct-id "user123"

        mpql engage --project-id 123456 --distinct-id "user123" "user456" "user789"
    LONGDESC
    option :where, type: :string, desc: "Filter expression"
    option :distinct_id, type: :array, desc: "User distinct ID(s)"
    option :page, type: :numeric, desc: "Result page number (starting from 0)"
    option :session_id, type: :string, desc: "Session ID for pagination"
    def engage
      params = optional_params(:where, :page, :session_id)
      distinct_ids = options[:distinct_id]
      if distinct_ids && distinct_ids.length == 1
        params[:distinct_id] = distinct_ids.first
      elsif distinct_ids && distinct_ids.length > 1
        conditions = distinct_ids.map { |id| %(properties["$distinct_id"] == "#{id}") }
        where_clause = conditions.join(" or ")
        params[:where] = params[:where] ? "(#{params[:where]}) and (#{where_clause})" : where_clause
      end
      result = client.engage(**params)
      output(result)
    rescue Mpql::Error => e
      error_exit(e)
    end

    desc "export", "Export raw event data"
    long_desc <<~LONGDESC
      Export raw event data for a specific event.

      Examples:

        mpql export --project-id 123456 --event "ScreenView" --from 7d --to today

        mpql export --project-id 123456 --event "Signed Up" --from 2026-03-01 --to 2026-03-09
    LONGDESC
    option :event, type: :string, required: true, desc: "Event name"
    option :from, type: :string, required: true, desc: "Start date"
    option :to, type: :string, required: true, desc: "End date"
    def export
      result = client.export(
        event: options[:event],
        from_date: parse_date(options[:from]),
        to_date: parse_date(options[:to])
      )
      output(result)
    rescue Mpql::Error => e
      error_exit(e)
    end

    desc "version", "Show mpql version"
    def version
      puts Mpql::VERSION
    end

    private

    def client
      apply_overrides
      @client ||= Client.new
    end

    def apply_overrides
      config = Mpql.configuration
      config.region = options[:region] if options[:region]
      config.project_id = options[:project_id]
    end

    def parse_date(value)
      DateParser.parse(value)
    end

    def output(data)
      formatter = case options[:format]
                  when "tsv"
                    Formatters::TsvFormatter.new(data)
                  when "table"
                    Formatters::TableFormatter.new(data)
                  else
                    Formatters::JsonFormatter.new(data, raw: options[:raw])
                  end
      $stdout.puts formatter.render
    end

    def error_exit(error)
      exit_code = case error
                  when AuthenticationError then 1
                  when ApiError then 2
                  when InputError then 3
                  when ConfigurationError then 4
                  else 1
                  end

      error_data = { error: error.class.name, message: error.message }
      $stdout.puts JSON.generate(error_data)
      exit exit_code
    end

    def optional_params(*keys)
      return {} if keys.empty?

      keys.each_with_object({}) do |key, hash|
        hash[key] = options[key] if options[key]
      end
    end
  end
end
