# frozen_string_literal: true

require "spec_helper"
require "openfeature/tck/rake_task"

RSpec.describe "The Rake task" do
  def rake(files)
    names = files.keys.map { |name| name.to_s.inspect }.join(", ")
    rakefile = "require \"openfeature/tck/rake_task\"\nOpenFeature::TCK::RakeTask.new(:tck, #{names})\n"
    in_directory(files.merge("Rakefile" => rakefile)) do |dir|
      Open3.capture2e(ChildProcess::ENVIRONMENT, RbConfig.ruby, Gem.bin_path("rake", "rake"), "tck", chdir: dir)
    end
  end

  def expect_failure(result, *texts)
    output, status = result
    expect(status).not_to be_success, output
    texts.each { |text| expect(output).to include(text) }
  end

  it "succeeds when every file wrote a passing result" do
    output, status = rake("one.rb": ChildProcess::SUITE, "two.rb": ChildProcess::SUITE)

    expect(status).to be_success, output
  end

  it "fails and names the file whose suite failed" do
    expect_failure(rake("one.rb": ChildProcess::SUITE, "two.rb": ChildProcess::FAILING_SUITE), "tck: did not pass: two.rb")
  end

  it "fails a file that never calls describe, although RSpec passes it" do
    ["", "#{ChildProcess::SUITE.lines.first}\n", "require \"openfeature/tck\"\nif false\nend\n"].each do |code|
      expect_failure(rake("empty.rb": code), "tck: empty.rb wrote no result", "tck: did not pass: empty.rb")
    end
  end

  it "fails a file with more than one suite, as one of them could be skipped unnoticed" do
    two = ChildProcess::SUITE + ChildProcess::SUITE.lines.last.sub('"child"', '"other"')

    expect_failure(rake("one.rb": two), "tck: one.rb wrote 2 results, and a file holds one suite", "tck: did not pass: one.rb")
  end

  it "fails a run that left without a word" do
    code = ChildProcess::SUITE.sub("control.method(:new_provider)", "-> { exit!(0) }")

    expect_failure(rake("one.rb": code), "tck: one.rb wrote no result")
  end

  it "fails when the suite passed and another example of the file did not" do
    code = "#{ChildProcess::SUITE}\nRSpec.describe(\"mine\") { it(\"fails\") { raise \"mine\" } }\n"

    expect_failure(rake("one.rb": code), "conformance PASSED", "tck: did not pass: one.rb")
  end

  it "needs at least one file" do
    expect { OpenFeature::TCK::RakeTask.new(:tck) }.to raise_error(ArgumentError, /name the spec files/)
  end
end
