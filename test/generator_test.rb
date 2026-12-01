# frozen_string_literal: true

require_relative "test_helper"
require "minitest/mock"
load File.expand_path("../script/generate", __dir__)

describe "Redis signature generation" do
  it "translates compound YARD types and preserves nested delimiters" do
    _(yard_type(nil)).must_equal("untyped")
    _(yard_type("Array<String, ...>")).must_equal("untyped")
    _(yard_type("optional, String")).must_equal("String")
    _(yard_type("String, Integer, String")).must_equal("(String | Integer)")
    _(yard_type("String, Object")).must_equal("untyped")
    _(yard_type("[String, Array[Integer]]")).must_equal("[String, untyped]")
    _(yard_type("Hash{String => Array<Integer>}")).must_equal("Hash[String, Array[Integer]]")
    _(yard_type("Hash{String}")).must_equal("Hash[untyped, untyped]")
    _(yard_type("Array<String, Integer>")).must_equal("Array[(String | Integer)]")
    _(yard_type("Array<String, Object>")).must_equal("Array[untyped]")
    _(yard_type("Enumerator<String>")).must_equal("Enumerator[String, untyped]")
    _(yard_type("Enumerator<String, nil>")).must_equal("Enumerator[String, nil]")
    _(yard_type("Array<'one,two', 'three'>")).must_equal('Array[("one,two" | "three")]')
    _(yard_type("::Redis::Client")).must_equal("::Redis::Client")
    _(split_top_level(%q('one\'two', "three|four", [x, y], (p|q), ))).must_equal(
      [%q('one\'two'), '"three|four"', "[x, y]", "(p|q)"]
    )
    _(yard_type("??invalid")).must_equal("untyped")
  end

  it "propagates an RBS prototype failure instead of generating incomplete signatures" do
    status = Minitest::Mock.new.expect(:success?, false)
    Open3.stub(:capture3, ["", "broken prototype input", status]) do
      failure = _(-> { generate_prototype(["broken.rb"]) }).must_raise(RuntimeError)
      _(failure.message).must_equal("rbs prototype failed:\nbroken prototype input")
    end
    status.verify
  end

  it "carries YARD annotations across visibility markers and clears them at declaration boundaries" do
    prototype = <<~RBS
      # @param [String] _name
      # @return [Integer]
      private
      def self?.sample: (untyped _name, ?name: untyped?) -> untyped
      # @param [String] name
      # @return [Integer]
      include Enumerable
      def other: (untyped name) -> untyped
      def exists?: () -> untyped
      def get: (String key) { () -> String } -> String
      def geosearch: (String key) -> untyped
      # @return [String]
      def lookup: () -> (untyped | nil)
    RBS
    result = enrich(prototype)
    _(result).must_include("def self?.sample: (String _name, ?name: String?) -> Integer")
    _(result).must_include("def other: (untyped name) -> untyped")
    _(result).must_include("def exists?: () -> bool")
    _(result).must_include("def get: (String key) { () -> String } -> String")
    _(result).must_include("def geosearch: (String key) -> ::Redis::geo_search_reply")
    _(result).must_include("def lookup: () -> String")
  end
end
