# frozen_string_literal: true

require "spec_helper"
require "json_schemer"

module OpenFeature
  module TCK
    RSpec.describe "The conformance report" do
      around { |example| Dir.mktmpdir { |dir| (@directory = dir) && example.run } }

      # The report schema is the one of https://github.com/open-feature/spec/pull/425, until the submodule has it. The
      # other is jsonschema/messages.schema.json of https://github.com/cucumber/messages, v35.0.0 (MIT).
      def schema(name) = JSONSchemer.schema(JSON.parse(File.read("#{__dir__}/fixtures/#{name}.schema.json")))

      def file(name) = "#{@directory}/#{name}"

      def written = Dir.children(@directory).sort

      # The report of a run named "test" and its messages, after both were checked against their schemas.
      def report(run)
        ConformanceReport.new(@directory, "test").write(run)
        report = JSON.parse(File.read(file("test.json")))
        messages = File.readlines(file("test.ndjson")).map { |line| JSON.parse(line) }
        expect(schema("conformance-report").validate(report).map { |error| error["error"] }).to be_empty
        envelope = schema("cucumber-messages-35")
        expect(messages.flat_map { |message| envelope.validate(message).map { |error| error["error"] } }).to be_empty
        [report, messages]
      end

      # What a consumer reads from the messages: each pickle with its result.
      def results(messages)
        all = ->(kind) { messages.filter_map { |message| message[kind] } }
        pickles = all["pickle"].to_h { |pickle| [pickle["id"], pickle] }
        cases = all["testCase"].to_h { |test| [test["id"], pickles.fetch(test["pickleId"])] }
        attempts = all["testCaseStarted"].to_h { |start| [start["id"], cases.fetch(start["testCaseId"])] }
        all["testStepFinished"].map { |step| [attempts.fetch(step["testCaseStartedId"]), step["testStepResult"]] }
      end

      def nameless(control) = -> { control.new_provider.tap { |p| def p.metadata = Struct.new(:name).new("") } }

      it "says what was tested, what was claimed and that it passed" do
        deviations = [
          KnownDeviation.new(summary: "has no connection", capability: :stale, issue: "https://example.org/1"),
          KnownDeviation.new(summary: "outdated", scenario: "Resolve values")
        ]
        report, = report(run_suite(capabilities: %i[object events configuration_change object], known_deviations: deviations))

        expect(report).to eq(
          "schemaVersion" => "1",
          "provider" => {"name" => "In-memory Provider", "language" => "ruby", "configuration" => "test"},
          "sdk" => {"name" => "openfeature-sdk", "version" => SDK::VERSION},
          "tck" => {
            "implementation" => "ruby-sdk-contrib/tools/openfeature-tck", "version" => VERSION, "specRevision" => Assets::REVISION
          },
          "backend" => {"backendType" => "in-process"},
          "declaration" => {"declared" => %w[@configuration-change @events @object]},
          "conformance" => "passed",
          "results" => {
            "format" => "cucumber-messages", "formatVersion" => Cucumber::Messages::VERSION, "location" => "test.ndjson",
            "digest" => "sha256:#{Digest::SHA256.file(file("test.ndjson")).hexdigest}"
          },
          "knownDeviations" => [
            {"capability" => "@stale", "issue" => "https://example.org/1", "summary" => "has no connection"}
          ]
        )
      end

      it "has one result for every scenario, a skipped one with its reason and a failed one with its step" do
        control = InMemoryControl.new
        run = run_suite(control:, new_provider: nameless(control), known_deviations: [
          KnownDeviation.new(summary: "has no name", scenario: "A provider identifies itself by name")
        ])
        report, messages = report(run)

        expect(report).to include("conformance" => "failed", "provider" => include("name" => "test"),
          "knownDeviations" => [{"scenario" => "A provider identifies itself by name", "summary" => "has no name"}])
        expect(results(messages).map { |pickle, result| [pickle["uri"], pickle["name"], result["status"], result["message"]] })
          .to eq(run.scenarios.map { |s| [s.path, s.name, s.status.to_s.upcase, s.reason] })
        expect(tally(run)).to eq(passed: 20, failed: 1, skipped: 44)
        expect(results(messages).map(&:last)).to include(
          include("status" => "SKIPPED", "message" => "not claimed: @events @stale"),
          include("status" => "FAILED", "message" => a_string_ending_with("the name is empty"))
        )
        expect(messages.last).to include("testRunFinished" => include("success" => false))
      end

      it "checks the messages against the schema of the major version that writes them" do
        expect(Cucumber::Messages::VERSION).to start_with("35.")
      end

      it "holds the feature files as they ran" do
        _, messages = report(run_suite)

        sources = messages.filter_map { |message| message["source"] }.to_h { |source| source.values_at("uri", "data") }
        expect(sources).to eq(Assets.files.select { |path, _| path.end_with?(".feature") })
      end

      it "calls a control custom that is neither of the two the specification knows" do
        report, = report(run_suite(controllable_config))

        expect(report["backend"]).to eq("backendType" => "custom")
      end

      it "holds no path, address or environment value of the suite's own" do
        api = ControlApi.new
        provider = InMemoryControl.new
        report, = report(run_suite(control: HttpControl.new(api.url), new_provider: provider.method(:new_provider)))

        expect(report["backend"]).to eq("backendType" => "http")
        text = written.map { |name| File.read(file(name)) }.join
        ["127.0.0.1", @directory, Dir.pwd, Dir.home].each { |value| expect(text).not_to include(value) }
      ensure
        api.close
      end

      it "takes a message that is no valid text" do
        _, messages = report(run_suite(new_provider: -> { raise "caf\xC3\xA9 \xFF".b }))

        expect(results(messages).map { |_, result| result["message"] }).to include(a_string_ending_with("café \uFFFD"))
      end

      it "names the commit of the submodule" do
        output, status = Open3.capture2e("git", "ls-files", "--stage", "open-feature-spec", chdir: File.expand_path("..", __dir__))

        expect(status).to be_success, output
        expect(output).to start_with("160000 #{Assets::REVISION} ")
      end

      describe "of a suite run by RSpec" do
        def earlier_report = %w[child.json child.ndjson].each { |name| File.write(file(name), "from an earlier run") }

        def expect_no_report(*arguments, **options)
          earlier_report
          output, status = rspec(*arguments, reports: @directory, **options)
          expect(status.exitstatus).to eq(1), output
          expect(written).to be_empty
          # It was not even tried.
          expect(output).not_to include("writing the report failed")
          output
        end

        it "is written beside the verdict" do
          output, status = rspec(reports: "#{@directory}/new")

          expect(status).to be_success, output
          expect(output).to include("tck [child]: report written to #{@directory}/new/child.json", "conformance PASSED")
          expect(JSON.parse(File.read(file("new/child.json")))).to include("conformance" => "passed")
        end

        it "is written for a run that failed" do
          _, status = rspec(code: ChildProcess::FAILING_SUITE, reports: @directory)

          expect(status.exitstatus).to eq(1)
          expect(JSON.parse(File.read(file("child.json")))).to include("conformance" => "failed")
        end

        it "is not written, nor removed, without TCK_REPORT_DIR" do
          earlier_report
          [nil, " "].each do |reports|
            output, status = rspec(reports:)

            expect(status).to be_success, output
            expect(output).not_to include("report written")
          end
          expect(written.map { |name| File.read(file(name)) }).to eq(["from an earlier run"] * 2)
        end

        it "is not written for a partial run, and an earlier one is removed" do
          expect(expect_no_report("-e", "identifies itself")).to include("conformance FAILED", "did not run")
        end

        it "is not written for a run without a result, and an earlier one is removed" do
          expect(expect_no_report("-e", "no such scenario")).to include("conformance NO RESULT")
          expect(expect_no_report("--dry-run")).to include("conformance NO RESULT")
          refused = ChildProcess::SUITE.sub("%i[object]", "%i[events]")
          expect(expect_no_report(code: refused)).to include("conformance NO RESULT")
          no_backend = ChildProcess::SUITE.sub("control:,", 'control: OpenFeature::TCK::ComposeControl.new("none.yaml"),')
          # A failing hook makes each scenario fail, which is still no result.
          ["", "RSpec.configure { |config| config.before { raise 'boom' } }\n"].each do |hook|
            expect(expect_no_report(code: no_backend + hook)).to include("conformance NO RESULT: the backend did not start")
          end
        end

        it "is not written when something failed around the scenarios, which it could not show" do
          ["config.after(:context)", "config.append_after(:suite)"].each do |hook|
            code = "#{ChildProcess::SUITE}\nRSpec.configure { |config| #{hook} { raise 'boom' } }\n"

            expect(expect_no_report(code:)).to include("conformance FAILED", "a hook or the runner failed")
          end
        end

        it "fails the run when it cannot be written" do
          File.write(file("taken"), "")
          output, status = rspec(reports: file("taken"))

          expect(status.exitstatus).to eq(1)
          expect(output).to include("tck [child]: conformance FAILED", "  writing the report failed: ")
        end

        it "needs a name of its own among the suites of a run" do
          two = ChildProcess::SUITE.sub('"child"', '"a/b"') + ChildProcess::SUITE.lines.last.sub('"child"', '"a-b"')
          output, status = rspec(code: two, reports: @directory)

          expect(status.exitstatus).to eq(1)
          expect(output).to include("tck [a-b]: conformance NO RESULT: another suite writes the same report")
          expect(written).to be_empty
        end
      end

      it "leaves no half of itself" do
        Dir.mkdir(file("test.json"))

        expect { ConformanceReport.new(@directory, "test").write(run_suite) }.to raise_error(SystemCallError)
        expect(written).to eq(["test.json"])
      end

      it "stays in its directory, whatever the name of the suite" do
        ConformanceReport.new(@directory, "../flagd/rpc").write(run_suite)

        expect(written).to eq(%w[..-flagd-rpc.json ..-flagd-rpc.ndjson])
      end
    end
  end
end
