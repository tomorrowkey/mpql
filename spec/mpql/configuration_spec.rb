# frozen_string_literal: true

RSpec.describe Mpql::Configuration do
  before do
    allow(File).to receive(:exist?).and_call_original
    allow(File).to receive(:exist?).with(File.expand_path("~/.mpql.yml")).and_return(false)
  end

  describe "defaults" do
    it "has nil credentials by default" do
      stub_const("ENV",
                 ENV.to_h.except("MIXPANEL_USERNAME", "MIXPANEL_SECRET", "MIXPANEL_PROJECT_ID", "MIXPANEL_REGION"))
      config = described_class.new
      expect(config.username).to be_nil
      expect(config.secret).to be_nil
      expect(config.project_id).to be_nil
    end

    it 'defaults region to "us"' do
      stub_const("ENV", ENV.to_h.except("MIXPANEL_REGION"))
      config = described_class.new
      expect(config.region).to eq("us")
    end
  end

  describe "#base_url" do
    it "returns US URL for us region" do
      config = described_class.new
      config.region = "us"
      expect(config.base_url).to eq("https://mixpanel.com")
    end

    it "returns EU URL for eu region" do
      config = described_class.new
      config.region = "eu"
      expect(config.base_url).to eq("https://eu.mixpanel.com")
    end

    it "returns IN URL for in region" do
      config = described_class.new
      config.region = "in"
      expect(config.base_url).to eq("https://in.mixpanel.com")
    end

    it "falls back to US URL for unknown region" do
      config = described_class.new
      config.region = "unknown"
      expect(config.base_url).to eq("https://mixpanel.com")
    end
  end

  describe "#validate!" do
    it "raises ConfigurationError when username is missing" do
      stub_const("ENV", ENV.to_h.except("MIXPANEL_USERNAME", "MIXPANEL_SECRET", "MIXPANEL_PROJECT_ID"))
      config = described_class.new
      config.secret = "secret"
      config.project_id = "123"
      expect { config.validate! }.to raise_error(Mpql::ConfigurationError, /USERNAME/)
    end

    it "raises ConfigurationError when secret is missing" do
      stub_const("ENV", ENV.to_h.except("MIXPANEL_USERNAME", "MIXPANEL_SECRET", "MIXPANEL_PROJECT_ID"))
      config = described_class.new
      config.username = "user"
      config.project_id = "123"
      expect { config.validate! }.to raise_error(Mpql::ConfigurationError, /SECRET/)
    end

    it "raises ConfigurationError when project_id is missing" do
      stub_const("ENV", ENV.to_h.except("MIXPANEL_USERNAME", "MIXPANEL_SECRET", "MIXPANEL_PROJECT_ID"))
      config = described_class.new
      config.username = "user"
      config.secret = "secret"
      expect { config.validate! }.to raise_error(Mpql::ConfigurationError, /PROJECT_ID/)
    end

    it "does not raise when all credentials are present" do
      stub_const("ENV", ENV.to_h.except("MIXPANEL_USERNAME", "MIXPANEL_SECRET", "MIXPANEL_PROJECT_ID"))
      config = described_class.new
      config.username = "user"
      config.secret = "secret"
      config.project_id = "123"
      expect { config.validate! }.not_to raise_error
    end
  end

  describe "ENV loading" do
    it "loads credentials from environment variables" do
      stub_const("ENV", ENV.to_h.merge(
                          "MIXPANEL_USERNAME" => "env_user",
                          "MIXPANEL_SECRET" => "env_secret",
                          "MIXPANEL_PROJECT_ID" => "env_123",
                          "MIXPANEL_REGION" => "eu"
                        ))
      config = described_class.new
      expect(config.username).to eq("env_user")
      expect(config.secret).to eq("env_secret")
      expect(config.project_id).to eq("env_123")
      expect(config.region).to eq("eu")
    end
  end

  describe "config file loading" do
    it "loads credentials from ~/.mpql.yml" do
      allow(File).to receive(:exist?).with(File.expand_path("~/.mpql.yml")).and_return(true)
      allow(YAML).to receive(:safe_load_file).and_return({
                                                           "username" => "file_user",
                                                           "secret" => "file_secret",
                                                           "project_id" => 456,
                                                           "region" => "in"
                                                         })
      stub_const("ENV",
                 ENV.to_h.except("MIXPANEL_USERNAME", "MIXPANEL_SECRET", "MIXPANEL_PROJECT_ID", "MIXPANEL_REGION"))

      config = described_class.new
      expect(config.username).to eq("file_user")
      expect(config.secret).to eq("file_secret")
      expect(config.project_id).to eq("456")
      expect(config.region).to eq("in")
    end

    it "ENV overrides config file values" do
      allow(File).to receive(:exist?).with(File.expand_path("~/.mpql.yml")).and_return(true)
      allow(YAML).to receive(:safe_load_file).and_return({
                                                           "username" => "file_user",
                                                           "secret" => "file_secret"
                                                         })
      stub_const("ENV", ENV.to_h.merge(
        "MIXPANEL_USERNAME" => "env_user"
      ).except("MIXPANEL_SECRET", "MIXPANEL_PROJECT_ID", "MIXPANEL_REGION"))

      config = described_class.new
      expect(config.username).to eq("env_user")
      expect(config.secret).to eq("file_secret")
    end
  end
end
