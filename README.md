# Logstash Mixin: Elasticsearch Auth Support

This gem is meant to be a dependency of any Logstash plugin that authenticates to
Elasticsearch with an `api_key`. It centralises the logic that decides how an
`api_key` value is presented in the `Authorization: ApiKey <credential>` header,
so the input, filter and output Elasticsearch plugins stay consistent and a new
credential format only needs to be supported in one place.

## Why

Historically each Elasticsearch plugin re-implemented this logic inline, and the
implementations drifted (some detected base64, some did not, some special-cased a
prefix). This mixin provides a single, well-tested and traceable implementation.

## Supported `api_key` shapes

| Input | Sent to Elasticsearch as |
|-------|--------------------------|
| raw `id:api_key` pair | `ApiKey <base64(id:api_key)>` |
| already base64-encoded `id:api_key` | `ApiKey <value>` (as-is) |
| any other opaque token (e.g. an Elastic Cloud API key, `essu_...`) | `ApiKey <value>` (as-is) |

A raw pair is detected as exactly one `:` separating two non-empty components
(`/\A[^:]+:[^:]+\z/`), matching the detection used by
`logstash-filter-elastic_integration` and the metricbeat Elasticsearch module.
The chosen handling is logged at `debug` level so it is traceable when diagnosing
authentication failures.

## Usage

```ruby
require 'logstash/plugin_mixins/elasticsearch_auth_support'

class LogStash::Outputs::Example < LogStash::Outputs::Base
  include LogStash::PluginMixins::ElasticsearchAuthSupport

  config :api_key, :validate => :password

  def register
    headers = {}
    if @api_key && @api_key.value
      headers['Authorization'] = elasticsearch_api_key_auth_header(@api_key)
    end
    # ...
  end
end
```

`elasticsearch_api_key_credential(api_key)` returns just the credential, and
`elasticsearch_api_key_auth_header(api_key)` returns the full `"ApiKey ..."`
header value. Both accept a `String`, a `LogStash::Util::Password` (anything
responding to `#value`), or `nil` (returning `nil`).

## License

Apache License 2.0. See [LICENSE](LICENSE).
