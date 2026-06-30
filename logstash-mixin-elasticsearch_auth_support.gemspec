Gem::Specification.new do |s|
  s.name          = 'logstash-mixin-elasticsearch_auth_support'
  s.version       = ::File.read('version').split("\n").first
  s.licenses      = %w(Apache-2.0)
  s.summary       = "Shared Elasticsearch authentication helpers for Logstash plugins, including api_key credential resolution"
  s.description   = "This gem is meant to be a dependency of any Logstash plugin that authenticates to Elasticsearch with an `api_key`. It centralises the logic that decides how an `api_key` value is presented in the `Authorization: ApiKey` header (raw `id:api_key` pair, base64-encoded pair, or an opaque Elastic Cloud API key) so the input/filter/output Elasticsearch plugins stay consistent."
  s.authors       = ['Arnaud Renard']
  s.email         = 'arnaud.renard@elastic.co'
  s.homepage      = 'https://github.com/arenard/logstash-mixin-elasticsearch_auth_support'
  s.require_paths = %w(lib)

  s.files = %w(lib spec).flat_map { |dir| Dir.glob("#{dir}/**/*") } + Dir.glob(["*.md", "LICENSE", "version"])

  s.test_files = s.files.grep(%r{^(test|spec|features)/})

  s.add_runtime_dependency 'logstash-core', '>= 6.8.0'

  s.add_development_dependency 'logstash-devutils'
  s.add_development_dependency 'rspec', '~> 3.9'
end
