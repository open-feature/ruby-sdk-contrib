# frozen_string_literal: true

require "spec_helper"

module OpenFeature
  module TCK
    RSpec.describe "OpenFeature::TCK.describe" do
      def hook(code) = "#{ChildProcess::SUITE}\nRSpec.configure { |config| #{code} }\n"

      def expect_failure(result, *texts)
        output, status = result
        expect(status.exitstatus).to eq(1), output
        texts.each { |text| expect(output).to include(text) }
        output
      end

      it "passes a suite that passes, and says so" do
        output, status = rspec

        expect(status).to be_success, output
        expect(output).to include("tck [child]: conformance PASSED, own tests none", "# not claimed: @lifecycle")
      end

      it "fails a suite with a failing scenario" do
        expect_failure(rspec(code: ChildProcess::FAILING_SUITE),
          "tck [child]: conformance FAILED", "failed: gherkin/metadata.feature", "the name is empty")
      end

      it "names the adopter's file and not its own" do
        # RSpec shows where each skipped example was declared.
        output, = rspec
        expect(output).to match(/# not claimed: @lifecycle\n +# \S*suite\.rb:4/)

        output = expect_failure(rspec(code: ChildProcess::FAILING_SUITE))

        expect(output).to match(/^rspec '?\S*suite\.rb\[1:\d+\]'? # OpenFeature provider conformance: child gherkin\/metadata/)
      end

      it "refuses what no run could answer, before it starts" do
        code = ChildProcess::SUITE.sub("capabilities: %i[object]", "capabilities: %i[events]")

        expect_failure(rspec(code:), "tck [child]: conformance NO RESULT: :events is claimed, but no scenario can test it")
      end

      describe "does not pass a partial run" do
        it "with one example selected" do
          expect_failure(rspec("-e", "identifies itself"), "conformance FAILED", "did not run: gherkin/errors.feature")
        end

        it "with a filter that matches nothing" do
          expect_failure(rspec("-e", "no such scenario"), "conformance NO RESULT: no scenario was run")
          expect_failure(rspec("--tag", "nothing"), "conformance NO RESULT: no scenario was run")
        end

        it "with a second suite filtered out" do
          two = ChildProcess::SUITE + ChildProcess::SUITE.lines.last.sub('"child"', '"other"')

          expect_failure(rspec("-e", "conformance: child", code: two),
            "tck [child]: conformance PASSED", "tck [other]: conformance NO RESULT")
        end

        it "with --fail-fast" do
          code = ChildProcess::SUITE.sub("control.method(:new_provider)", '-> { raise "no" }')

          expect_failure(rspec("--fail-fast", code:), "1 failed", "did not run: gherkin/metadata.feature")
        end

        it "with a scenario that a hook skips" do
          code = hook('config.before { |example| skip "not today" if example.description.include?("identifies") }')

          expect_failure(rspec(code:), "conformance FAILED", "did not run: gherkin/metadata.feature")
        end

        it "with a dry run" do
          expect_failure(rspec("--dry-run"), "conformance NO RESULT: a dry run gives no result")
        end
      end

      describe "does not let a failure pass" do
        it "that a hook marks as pending" do
          code = "#{ChildProcess::FAILING_SUITE}\n" \
            'RSpec.configure { |c| c.before { |example| pending "known" if example.description.include?("identifies") } }'

          expect_failure(rspec(code:), "conformance FAILED", "failed: gherkin/metadata.feature")
        end

        it "nor a passing scenario that a hook expects to fail" do
          code = hook('config.before { |example| pending "known" if example.description.include?("identifies") }')

          expect_failure(rspec(code:), "conformance FAILED", "failed: gherkin/metadata.feature")
        end

        it "nor a hook failure that hides behind a pending example" do
          code = hook('config.before { |e| pending "known" if e.description.include?("identifies") }; ' \
            'config.after { |e| raise "boom" if e.description.include?("identifies") }')

          expect_failure(rspec(code:), "conformance FAILED", "failed: gherkin/metadata.feature", "marked pending")
        end

        it "nor one that passed when it was tried again" do
          code = <<~RUBY
            require "openfeature/tck"

            control = OpenFeature::TCK::InMemoryControl.new
            attempts = 0
            OpenFeature::TCK.describe "child", control:,
              new_provider: -> { ((attempts += 1) == 1) ? raise("flaky") : control.new_provider }

            RSpec.configure do |config|
              config.around do |procsy|
                procsy.run
                next unless procsy.example.exception

                procsy.example.instance_variable_set(:@exception, nil)
                procsy.run
              end
            end
          RUBY

          expect_failure(rspec(code:), "conformance FAILED", "1 failed", "flaky")
        end
      end

      describe "fails the verdict, not only the command, for a failing hook" do
        it "around a scenario" do
          ["config.before { raise 'boom' }", "config.after { raise 'boom' }"].each do |code|
            expect_failure(rspec(code: hook(code)), "conformance FAILED", "failed outside its steps: boom")
          end
        end

        it "around the suite" do
          ["config.after(:context) { raise 'boom' }", "config.after(:suite) { raise 'boom' }",
            "config.append_after(:suite) { raise 'boom' }"].each do |code|
            expect_failure(rspec(code: hook(code)), "conformance FAILED", "a hook or the runner failed outside a scenario")
          end
        end
      end

      describe "keeps the exit code at 1 when the suite did not pass" do
        it "against --failure-exit-code 0" do
          expect_failure(rspec("--failure-exit-code", "0", code: ChildProcess::FAILING_SUITE), "so the exit code is 1")
        end

        it "against error_exit_code = 0" do
          code = "#{ChildProcess::FAILING_SUITE}\nRSpec.configure { |c| c.failure_exit_code = c.error_exit_code = 0 }"

          expect_failure(rspec(code:), "so the exit code is 1")
        end

        it "against an exit 0 in the middle of the run" do
          code = ChildProcess::SUITE.sub("control.method(:new_provider)", "-> { exit 0 }")

          expect_failure(rspec(code:), "conformance FAILED", "so the exit code is 1")
        end

        it "against an exit 0 while the files load" do
          expect_failure(rspec(code: "#{ChildProcess::SUITE}\nexit 0\n"), "so the exit code is 1")
        end

        it "against --failure-exit-code 0 for a suite that describe refuses" do
          code = ChildProcess::SUITE.sub("capabilities: %i[object]", "capabilities: %i[events]")

          expect_failure(rspec("--failure-exit-code", "0", code:), "NO RESULT: :events is claimed", "so the exit code is 1")
        end

        it "against --failure-exit-code 0 for a dry run" do
          expect_failure(rspec("--dry-run", "--failure-exit-code", "0"), "a dry run gives no result", "so the exit code is 1")
        end

        it "but not in a process the run forked" do
          output, status = ruby("#{ChildProcess::SUITE}\nProcess.wait(fork {})\nputs \"forked: \#{$?.exitstatus}\"\n")

          expect(output).to include("forked: 0")
          expect(status.exitstatus).to eq(1)
        end
      end

      describe "under rspec/autorun" do
        def autorun(suite) = ruby("require \"rspec/autorun\"\n#{suite}")

        it "passes what passes" do
          output, status = autorun(ChildProcess::SUITE)

          expect(status).to be_success, output
          expect(output).to include("conformance PASSED")
        end

        it "fails what fails" do
          expect_failure(autorun(ChildProcess::FAILING_SUITE), "conformance FAILED")
        end

        it "fails a run that an exit 0 cut short" do
          code = ChildProcess::SUITE.sub("control.method(:new_provider)", "-> { exit 0 }")

          expect_failure(autorun(code), "so the exit code is 1")
        end
      end
    end
  end
end
