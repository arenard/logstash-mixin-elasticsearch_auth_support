# encoding: utf-8

require 'logstash/namespace'
require 'logstash/plugin'
require 'base64'

module LogStash
  module PluginMixins
    ##
    # `ElasticsearchAuthSupport` centralises the logic that decides how an
    # Elasticsearch `api_key` value must be presented in the
    # `Authorization: ApiKey <credential>` header, so the input, filter and output
    # Elasticsearch plugins stay consistent and a new credential format only needs
    # to be supported in one place.
    #
    # Three `api_key` shapes are recognised:
    #
    #   1. a raw `id:api_key` pair                -> base64-encoded (as Elasticsearch expects)
    #   2. an already base64-encoded `id:api_key` -> used as-is
    #   3. any other opaque token (for example an Elastic Cloud API key) -> used as-is
    #
    # When a logger is provided, the chosen handling is logged at `debug` level so
    # the transformation is traceable when diagnosing authentication failures.
    #
    # Two equivalent entry points are offered:
    #
    #   * the stateless module functions
    #     `ElasticsearchAuthSupport.api_key_auth_header(api_key, logger: logger)` and
    #     `.api_key_credential(...)`, usable from any helper/class-method context; and
    #   * instance methods `#elasticsearch_api_key_auth_header` /
    #     `#elasticsearch_api_key_credential` added by `include`-ing this module into
    #     a `LogStash::Plugin` (they delegate to the module functions using the host
    #     plugin's `logger`).
    #
    # See https://github.com/logstash-plugins/logstash-input-elasticsearch/issues/236
    # for the original `id:api_key` / base64 handling this mixin preserves.
    module ElasticsearchAuthSupport

      # A raw, non-encoded `id:api_key` pair: exactly one `:` separating two
      # non-empty components. Mirrors the detection used by
      # `logstash-filter-elastic_integration` and the metricbeat Elasticsearch module.
      ID_API_KEY_PATTERN = /\A[^:]+:[^:]+\z/.freeze

      # ===== Stateless utility API (no plugin instance required) =====

      ##
      # Builds the full `Authorization` header value (`"ApiKey <credential>"`).
      #
      # @param api_key [String, LogStash::Util::Password, #value, nil]
      # @param logger [#debug, nil] optional logger for traceability
      # @return [String, nil] the header value, or `nil` when no api_key is set
      def self.api_key_auth_header(api_key, logger: nil)
        credential = api_key_credential(api_key, logger: logger)
        credential && "ApiKey #{credential}"
      end

      ##
      # Resolves the credential to place after `ApiKey ` in the `Authorization`
      # header, choosing the representation based on the detected `api_key` shape.
      #
      # @param api_key [String, LogStash::Util::Password, #value, nil]
      # @param logger [#debug, nil] optional logger for traceability
      # @return [String, nil]
      def self.api_key_credential(api_key, logger: nil)
        value = api_key.respond_to?(:value) ? api_key.value : api_key
        return nil if value.nil? || value.empty?

        if base64?(value)
          logger && logger.debug("`api_key` looks base64-encoded; sending it to Elasticsearch as-is")
          value
        elsif value.match?(ID_API_KEY_PATTERN)
          logger && logger.debug("`api_key` looks like an `id:api_key` pair; base64-encoding it")
          Base64.strict_encode64(value)
        else
          logger && logger.debug("`api_key` is neither base64-encoded nor an `id:api_key` pair; sending it to Elasticsearch as-is (for example an Elastic Cloud API key)")
          value
        end
      end

      # True when `value` is a valid standard-base64 string (round-trips cleanly).
      def self.base64?(value)
        value == Base64.strict_encode64(Base64.strict_decode64(value))
      rescue ArgumentError
        false
      end

      # ===== Instance-mixin convenience (include into a LogStash::Plugin) =====

      ##
      # @api internal (use: `LogStash::Plugin::include`)
      # @param base [Class]: a class that inherits `LogStash::Plugin`
      # @return [void]
      def self.included(base)
        fail(ArgumentError, "`#{base}` must inherit LogStash::Plugin") unless base < LogStash::Plugin
      end

      # Instance equivalent of {.api_key_auth_header}, using the host plugin's logger.
      def elasticsearch_api_key_auth_header(api_key)
        ElasticsearchAuthSupport.api_key_auth_header(api_key, logger: logger)
      end

      # Instance equivalent of {.api_key_credential}, using the host plugin's logger.
      def elasticsearch_api_key_credential(api_key)
        ElasticsearchAuthSupport.api_key_credential(api_key, logger: logger)
      end
    end
  end
end
