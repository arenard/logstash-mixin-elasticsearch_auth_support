## 0.1.0
  - Initial release: `ElasticsearchAuthSupport` mixin providing `api_key` credential resolution for the `Authorization: ApiKey` header. Recognises a raw `id:api_key` pair (base64-encoded), an already base64-encoded pair (used as-is), and any other opaque token such as an Elastic Cloud API key (used as-is), logging the chosen handling at debug level.
