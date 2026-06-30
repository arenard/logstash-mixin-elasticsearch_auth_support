# encoding: utf-8

require "logstash/devutils/rspec/spec_helper"
require "logstash/plugin_mixins/elasticsearch_auth_support"
require "logstash/filters/base"
require "base64"

describe LogStash::PluginMixins::ElasticsearchAuthSupport do
  let(:encoded_pair) { Base64.strict_encode64("id:api-key") }
  let(:cloud_key) { "essu_VFZGblZreFhTekJ4ZDB4M2NHUnZRMEU2YzNWd1pYSnpaV055WlhRPQ==AAAAAAAA" }

  shared_examples "api_key credential resolution" do
    it "base64-encodes a raw id:api_key pair" do
      expect(resolve_credential.call("id:api-key")).to eq(encoded_pair)
    end

    it "passes an already base64-encoded pair through as-is" do
      expect(resolve_credential.call(encoded_pair)).to eq(encoded_pair)
    end

    it "passes an Elastic Cloud API key (essu_) through verbatim" do
      expect(resolve_credential.call(cloud_key)).to eq(cloud_key)
    end

    it "treats a value with more than one colon as opaque (verbatim)" do
      expect(resolve_credential.call("a:b:c")).to eq("a:b:c")
    end

    it "unwraps a LogStash::Util::Password" do
      expect(resolve_credential.call(LogStash::Util::Password.new("id:api-key"))).to eq(encoded_pair)
    end

    it "returns nil for nil or empty" do
      expect(resolve_credential.call(nil)).to be_nil
      expect(resolve_credential.call("")).to be_nil
    end
  end

  describe "module functions" do
    describe ".api_key_credential" do
      let(:resolve_credential) do
        ->(value) { described_class.api_key_credential(value) }
      end
      include_examples "api_key credential resolution"
    end

    describe ".api_key_auth_header" do
      it "wraps the credential in an `ApiKey ` header" do
        expect(described_class.api_key_auth_header("id:api-key")).to eq("ApiKey #{encoded_pair}")
      end

      it "passes an Elastic Cloud API key through verbatim" do
        expect(described_class.api_key_auth_header(cloud_key)).to eq("ApiKey #{cloud_key}")
      end

      it "returns nil when no api_key is provided" do
        expect(described_class.api_key_auth_header(nil)).to be_nil
      end
    end

    describe ".base64?" do
      it "is true for valid standard base64 and false otherwise" do
        expect(described_class.base64?(encoded_pair)).to be(true)
        expect(described_class.base64?("id:api-key")).to be(false)
        expect(described_class.base64?(cloud_key)).to be(false)
      end
    end
  end

  describe "instance mixin" do
    let(:plugin_class) do
      Class.new(LogStash::Filters::Base) do
        include LogStash::PluginMixins::ElasticsearchAuthSupport
        config_name "test_elasticsearch_auth_support"
        def register; end
        def filter(event); end
      end
    end

    subject(:plugin) { plugin_class.new({}) }

    it "is only includable into a LogStash::Plugin" do
      expect { Class.new { include LogStash::PluginMixins::ElasticsearchAuthSupport } }
        .to raise_error(ArgumentError, /must inherit LogStash::Plugin/)
    end

    describe "#elasticsearch_api_key_credential" do
      let(:resolve_credential) do
        ->(value) { plugin.elasticsearch_api_key_credential(value) }
      end
      include_examples "api_key credential resolution"
    end

    describe "#elasticsearch_api_key_auth_header" do
      it "wraps the credential in an `ApiKey ` header" do
        expect(plugin.elasticsearch_api_key_auth_header("id:api-key")).to eq("ApiKey #{encoded_pair}")
      end
    end
  end
end
