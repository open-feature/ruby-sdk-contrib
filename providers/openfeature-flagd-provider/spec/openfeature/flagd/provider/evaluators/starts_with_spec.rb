# frozen_string_literal: true

require "spec_helper"

RSpec.describe OpenFeature::Flagd::Provider::Evaluators::StartsWith do
  describe ".evaluate" do
    subject(:evaluate) { described_class.evaluate(args) }

    context "with matching prefix" do
      let(:args) { ["hello world", "hello"] }

      it "returns true" do
        expect(evaluate).to be true
      end
    end

    context "with non-matching prefix" do
      let(:args) { ["hello world", "world"] }

      it "returns false" do
        expect(evaluate).to be false
      end
    end

    context "with exact string match" do
      let(:args) { ["hello", "hello"] }

      it "returns true" do
        expect(evaluate).to be true
      end
    end

    context "with empty prefix" do
      let(:args) { ["hello", ""] }

      it "returns true (empty string is a prefix of any string)" do
        expect(evaluate).to be true
      end
    end

    context "with empty input string" do
      let(:args) { ["", "hello"] }

      it "returns false" do
        expect(evaluate).to be false
      end
    end

    context "with both empty strings" do
      let(:args) { ["", ""] }

      it "returns true" do
        expect(evaluate).to be true
      end
    end

    context "with case sensitivity" do
      context "when cases match" do
        let(:args) { ["Hello", "He"] }

        it "returns true" do
          expect(evaluate).to be true
        end
      end

      context "when cases do not match" do
        let(:args) { ["Hello", "he"] }

        it "returns false" do
          expect(evaluate).to be false
        end
      end
    end

    context "with Unicode strings" do
      context "with matching Unicode prefix" do
        let(:args) { ["héllo world", "hél"] }

        it "returns true" do
          expect(evaluate).to be true
        end
      end

      context "with non-matching Unicode prefix" do
        let(:args) { ["héllo world", "hel"] }

        it "returns false" do
          expect(evaluate).to be false
        end
      end

      context "with emoji" do
        let(:args) { ["🎉 party", "🎉"] }

        it "returns true" do
          expect(evaluate).to be true
        end
      end
    end

    context "with incorrect argument count" do
      context "with no arguments" do
        let(:args) { [] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "with one argument" do
        let(:args) { ["hello"] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "with three arguments" do
        let(:args) { ["hello", "world", "extra"] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end
    end

    context "with nil arguments" do
      context "when first argument is nil" do
        let(:args) { [nil, "hello"] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when second argument is nil" do
        let(:args) { ["hello", nil] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when both arguments are nil" do
        let(:args) { [nil, nil] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end
    end

    context "with non-string arguments" do
      context "when first argument is a number" do
        let(:args) { [123, "hello"] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when second argument is a number" do
        let(:args) { ["hello", 123] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when first argument is a boolean" do
        let(:args) { [true, "hello"] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when second argument is a boolean" do
        let(:args) { ["hello", false] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when first argument is an array" do
        let(:args) { [["hello"], "hello"] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when second argument is an array" do
        let(:args) { ["hello", ["hello"]] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when first argument is a hash" do
        let(:args) { [{ key: "value" }, "hello"] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when second argument is a hash" do
        let(:args) { ["hello", { key: "value" }] }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end
    end

    context "when args is not an array" do
      context "when args is a string" do
        let(:args) { "hello" }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when args is a hash" do
        let(:args) { { string: "hello", prefix: "he" } }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end

      context "when args is nil" do
        let(:args) { nil }

        it "returns nil" do
          expect(evaluate).to be nil
        end
      end
    end

    context "with partial word match" do
      let(:args) { ["user@example.com", "user@"] }

      it "returns true" do
        expect(evaluate).to be true
      end
    end

    context "with prefix longer than string" do
      let(:args) { ["hi", "hello"] }

      it "returns false" do
        expect(evaluate).to be false
      end
    end

    context "with whitespace" do
      context "with leading whitespace in string" do
        let(:args) { ["  hello", "hello"] }

        it "returns false" do
          expect(evaluate).to be false
        end
      end

      context "with leading whitespace in prefix" do
        let(:args) { ["hello", "  he"] }

        it "returns false" do
          expect(evaluate).to be false
        end
      end

      context "with matching whitespace" do
        let(:args) { ["  hello", "  he"] }

        it "returns true" do
          expect(evaluate).to be true
        end
      end
    end
  end
end
