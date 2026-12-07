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

The `OpenFeature::Flagd` supports multiple configuration options that dictate how the SDK communicates with flagd.
Options can be defined in the constructor or as environment variables, with constructor options having the highest precedence.

### Available options

| Option name       | Environment variable name        | Type    | Default   |
| -----------       | -------------------------         | ------- | --------- |
| host              | FLAGD_HOST                        | string  | localhost |
| port              | FLAGD_PORT                        | number  | 8013      |
| tls               | FLAGD_TLS                         | boolean | false     |
| unix_socket_path  | FLAGD_SOCKET_PATH                 | string  | nil       |
| root_cert_path    | FLAGD_SERVER_CERT_PATH            | string  | nil       |
| target_uri        | FLAGD_TARGET_URI                  | string  | nil       |
| default_authority | FLAGD_DEFAULT_AUTHORITY           | string  | nil       |

### Example using TCP

```ruby
OpenFeature::SDK.configure do |config|
    # your provider of choice
    config.provider = OpenFeature::Flagd::Provider.configure do |provider_config|
        provider_config.host = "localhost"
        provider_config.port = 8013
        provider_config.tls = false
    end
end
```

### Example using a Unix socket

```ruby
OpenFeature::SDK.configure do |config|
    # your provider of choice
    config.provider = OpenFeature::Flagd::Provider.configure do |provider_config|
        provider_config.unix_socket_path = "tmp/flagd.sock"
    end
end
```


### Example using a secure connection

```ruby
OpenFeature::SDK.configure do |config|
    # your provider of choice
    config.provider = OpenFeature::Flagd::Provider.configure do |provider_config|
        provider_config.host = "localhost"
        provider_config.port = 8013
        provider_config.tls = true
        provider_config.root_cert_path = './ca.pem'
    end
end
```

### Example using custom name resolution

The `target_uri` option allows you to use custom name resolution schemes (e.g., `envoy://` for service mesh integration), which overrides the host/port configuration:

```ruby
OpenFeature::SDK.configure do |config|
    config.provider = OpenFeature::Flagd::Provider.configure do |provider_config|
        provider_config.target_uri = "envoy://xds"
    end
end
```

### Example using default authority

The `default_authority` option overrides the `:authority` header, which some proxies use for routing:

```ruby
OpenFeature::SDK.configure do |config|
    config.provider = OpenFeature::Flagd::Provider.configure do |provider_config|
        provider_config.host = "localhost"
        provider_config.port = 8013
        provider_config.default_authority = "flagd.example.com"
    end
end
```

If no environment variables are set the [default configuration](./lib/openfeature/flagd/provider/configuration.rb) is set

## Contributing

https://github.com/open-feature/ruby-sdk-contrib
