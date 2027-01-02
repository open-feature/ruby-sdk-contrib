# OpenFeature Provider TCK (Ruby)

A conformance suite for OpenFeature providers. It runs the canonical scenarios of the OpenFeature specification against your provider, as RSpec examples, and says whether the provider conforms.

It is the Ruby implementation of [Appendix F][appendix-f], which defines the scenarios, the flag set, the control API and the capabilities for every language. Anything not specific to Ruby is explained there.

**Status:** experimental and not published yet. Expect breaking changes.

## Add your provider

Write a spec file in a folder of its own, such as `tck/`, so that a plain `rspec` does not run it. Add `gem "openfeature-tck", path: "../../tools/openfeature-tck"` to the Gemfile.

### A provider with a backend

```ruby
# tck/my_provider_spec.rb
require "openfeature/tck"

backend = OpenFeature::TCK::ComposeControl.new("tck/docker-compose.yaml")

OpenFeature::TCK.describe "my-provider",
  control: backend,
  new_provider: -> { MyProvider.new(host: backend.host, port: backend.port(8013)) },
  capabilities: %i[object variants targeting]
```

The suite starts the backend once, asks `new_provider` for a provider for each scenario and removes the backend at the end. The Compose file describes a service `backend` that offers the [control API][control-api] on port 8080 and serves the [canonical flag set][flags]. Publish its ports without choosing the host ports:

```yaml
services:
  backend:
    image: ghcr.io/open-feature/flagd-testbed:v4.0.0-beta.5
    ports:
      - 8013
      - 8080
```

The machine needs the `docker compose` command, in a version that knows `pull --policy`. For Podman, set `DOCKER_HOST` to its socket. Pressing Ctrl-C twice can leave the stack running: `docker compose ls` shows it, and `docker compose -p openfeature-tck-... down --volumes` removes it.

If the backend already runs, use `OpenFeature::TCK::HttpControl.new("http://127.0.0.1:8080")`.

### A provider without a backend

It changes its flags in the process, with a control of its own: any object with `backend_type`, `prepare_scenario` and `change_flag` (and, to claim `:stale`, `disconnect` and `reconnect`). `InMemoryControl` is the example, for the in-memory provider of the SDK:

```ruby
control = OpenFeature::TCK::InMemoryControl.new

OpenFeature::TCK.describe "in-memory",
  control:,
  new_provider: control.method(:new_provider),
  capabilities: %i[events configuration_change object]
```

`OpenFeature::TCK.canonical_flags` has the flag set, to seed your flags from. `backend_type` says how the control changes the backend, and the output shows it: `:in_process` if it changes the provider in this process. `:http` is for the control API, which a provider that has a backend must use.

## Run it

```ruby
# Rakefile
require "openfeature/tck/rake_task"

OpenFeature::TCK::RakeTask.new(:tck, "tck/my_provider_spec.rb")
```

`bundle exec rake tck` runs each file and fails unless each one wrote exactly one passing result, so put one suite in a file. Use it in CI: a file that never calls `describe`, for example because of an `if`, passes under a plain `rspec`. A second `describe` in the file that an `if` leaves out is not noticed.

`bundle exec rspec tck/my_provider_spec.rb` works as well, and `-e` runs single scenarios for debugging. Such a run never passes.

## Claim capabilities

Scenarios without a tag are the basics. They always run. The others run only if you claim all their capabilities, and **nothing is claimed by default**. One failing scenario of a claimed capability fails the run, so claim what the provider supports completely.

| Capability | The provider |
| --- | --- |
| `:events` | emits events; claim it with `:configuration_change` or `:stale` |
| `:configuration_change` | notices a changed flag and says so |
| `:stale` | becomes stale when it loses its backend |
| `:lifecycle` | has an `init` that reaches its backend, and a `shutdown` |
| `:unavailable` | reports an error when the backend cannot be reached; needs `new_unavailable_provider:` |
| `:reinitialization` | can be initialized again after a shutdown |
| `:object` | resolves structured values |
| `:variants` | names the variant |
| `:disabled_flags` | resolves a disabled flag to the caller's default |
| `:targeting` | resolves differently for a matching context |
| `:standard_reasons` | uses the standard reasons with their standard meanings |
| `:string_typing` | reports a mismatch for a boolean or integer flag requested as a string |
| `:fully_typed_values` | does the same for float and structured flags |
| `:numeric_coercion` | converts between integer and float only without loss |
| `:large_integers` | resolves integers up to 2^53 - 1 |

`:caching` is reserved and has no scenarios.

If a **defect** keeps you from claiming a capability, or makes a basic scenario fail, say so. It explains the result and never changes it:

```ruby
known_deviations: [
  OpenFeature::TCK::KnownDeviation.new(capability: :numeric_coercion, summary: "narrows 0.5 to 0", issue: "https://...")
]
```

An `issue` is a complete web address; leave it out if the defect is not tracked.

Use `scenario: "name in the feature file"` instead of `capability:` for a failing basic scenario.

## Read the result

```
tck [in-memory]: conformance PASSED, own tests none
  55 passed, 0 failed, 10 skipped, 0 did not run
  backend control: in_process
  claimed: @events, @configuration-change, @object, ...
  not claimed: @lifecycle (a MUST behind it: ...), @reinitialization, @stale, ...
  not expressible in Ruby: nothing
```

- **FAILED:** a scenario that should have run failed or did not run, or a hook failed. Each one is listed with its file, line and step.
- **NO RESULT:** the run could not take place: the backend did not start, nothing was selected, or the suite was refused, for example for a claim no scenario can test.

Either way the command fails. RSpec lists each skipped scenario with its reason.

A test process cannot promise that every way out of it ends in a failure, so CI uses the [Rake task](#run-it), which checks the result from outside.

## Write a conformance report

Set `TCK_REPORT_DIR` and each suite writes two files, in the form of the specification's [report schema](https://github.com/open-feature/spec/pull/425):

- `<name>.json`: provider, SDK, TCK and spec revision, how the backend was driven, the claimed capabilities, `conformance` (`passed` or `failed`) and the known deviations.
- `<name>.ndjson`: the results as [Cucumber Messages](https://github.com/cucumber/messages), one for every scenario, skipped ones included with their reason.

```sh
TCK_REPORT_DIR=reports bundle exec rake tck
```

Suites that share a directory need different names. Two in one process are refused, but of two that run one after the other, as with the Rake task, the later one overwrites the earlier one.

A run in which a scenario did not run, or that gave no result, writes no report and removes an earlier one. So does a run in which something failed around the scenarios, such as a hook. If the report cannot be written, the run fails. A file that never calls `describe` leaves the report of an earlier run in place, so use an empty directory in CI.

The suite puts no path, address or environment value into the files. The message of a failure is the exception's own text, so read it before you publish a report.

## Options of `describe`

| Option | Default | |
| --- | --- | --- |
| `new_unavailable_provider:` | none | a provider that cannot reach its backend |
| `capabilities:` | none | what the provider claims |
| `known_deviations:` | none | defects that explain an unclaimed capability or a failure |
| `event_timeout:` | 12 | seconds to wait for an event, unless the scenario says how long |
| `ready_timeout:` | 30 | seconds the provider may take to get ready, and the limit for any other single call |
| `startup_timeout:` | 60 | seconds the backend may take to start, pulling its images not included |

## Limits

- Appendix F also requires a way to add scenarios of your own. It is not there yet and follows in a later version. Until then the output says `own tests none`.
- The SDK replaces a value of the wrong type with `TYPE_MISMATCH` itself, so the wrong-type scenarios only catch a provider that converts the value.
- An exception that a provider raises while the SDK shuts it down is not seen, because the SDK only logs it. The scenarios of `:lifecycle` call `shutdown` directly and do see it.
- A provider that hangs in `init` takes `ready_timeout` in every scenario.

## Development

`bundle exec rake` tests the suite and runs it against the in-memory provider (`tck/`). It needs no containers.

The scenarios come from the `open-feature-spec` submodule (`git submodule update --init`), and every load checks their digest. After moving the submodule, run the tests: the messages name the new digest and commit for `lib/openfeature/tck/assets.rb`, and the gemspec lists the files by name. A capability this library does not know gives no result until it is added to `capability.rb`.

[appendix-f]: https://github.com/open-feature/spec/blob/main/specification/appendix-f-provider-conformance.md
[control-api]: https://github.com/open-feature/spec/blob/main/specification/assets/provider-tck/openapi/control-api.yaml
[flags]: https://github.com/open-feature/spec/blob/main/specification/assets/provider-tck/flags/canonical-flags.json
