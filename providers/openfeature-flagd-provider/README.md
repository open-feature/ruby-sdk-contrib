# OpenFeature flagd Provider for Ruby

This is the Ruby [provider](https://openfeature.dev/docs/specification/sections/providers) implementation of the [flagd](https://flagd.dev/)

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'openfeature-flagd-provider'
```

And then execute:

```sh
bundle install
```

Or install it yourself as:

```sh
gem install openfeature-flagd-provider
```

> [!NOTE]
> The gRPC bindings are generated at build time and not committed, so Bundler `git:` sources won't work. To use unreleased code, clone the repo, run `bundle exec rake generate` in this directory (it initializes the `schemas` submodule if needed), and reference it with `path:`.

## Usage

`OpenFeature::Flagd::Provider` supports multiple configuration options that dictate how the SDK communicates with flagd.
Options can be defined via `#configure` (using a block or keyword arguments) or as environment variables, with `#configure` options having the highest precedence.

### Available options

| Option name       | Environment variable name | Type    | Default   |
| -----------       | ------------------------- | ------- | --------- |
| host              | FLAGD_HOST                | string  | localhost |
| port              | FLAGD_PORT                | number  | 8013      |
| tls               | FLAGD_TLS                 | boolean | false     |
| unix_socket_path  | FLAGD_SOCKET_PATH         | string  | nil       |
| root_cert_path    | FLAGD_SERVER_CERT_PATH    | string  | nil       |
| target_uri        | FLAGD_TARGET_URI          | string  | nil       |
| default_authority | FLAGD_DEFAULT_AUTHORITY   | string  | nil       |

`target_uri` overrides `host`/`port` (and `unix_socket_path`) when set and accepts custom gRPC name-resolution targets such as `envoy://authority/endpoint`. `default_authority` sets the `grpc.default_authority` channel argument, which overrides the `:authority` header used by proxies.

### Example using TCP

```ruby
require "open_feature/sdk"
require "openfeature/flagd/provider"

provider = OpenFeature::Flagd::Provider.build_client
provider.configure do |provider_config|
  provider_config.host = "localhost"
  provider_config.port = 8013
  provider_config.tls = false
end

OpenFeature::SDK.configure do |config|
  config.set_provider(provider)
end

client = OpenFeature::SDK.build_client
enabled = client.fetch_boolean_value(flag_key: "boolean-flag", default_value: false)
```

Options can also be passed as keyword arguments:

```ruby
provider = OpenFeature::Flagd::Provider.build_client
provider.configure(host: "localhost", port: 8013, tls: false)
```

### Example using a Unix socket

```ruby
require "open_feature/sdk"
require "openfeature/flagd/provider"

provider = OpenFeature::Flagd::Provider.build_client
provider.configure do |provider_config|
  provider_config.unix_socket_path = "tmp/flagd.sock"
end

OpenFeature::SDK.configure do |config|
  config.set_provider(provider)
end
```

### Example using a secure connection

```ruby
require "open_feature/sdk"
require "openfeature/flagd/provider"

provider = OpenFeature::Flagd::Provider.build_client
provider.configure do |provider_config|
  provider_config.host = "localhost"
  provider_config.port = 8013
  provider_config.tls = true
  provider_config.root_cert_path = "./ca.pem" # optional custom CA certificate
end

OpenFeature::SDK.configure do |config|
  config.set_provider(provider)
end
```

If no explicit options or environment variables are set, `OpenFeature::Flagd::Provider.build_client` uses the [default configuration](./lib/openfeature/flagd/provider/configuration.rb).

## Contributing

https://github.com/open-feature/ruby-sdk-contrib
