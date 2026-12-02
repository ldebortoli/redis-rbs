# frozen_string_literal: true

require_relative "test_helper"
require "yaml"

describe "generated signature coverage" do
  before do
    @redis_root = Gem.loaded_specs.fetch("redis").full_gem_path
    @signature = File.read(File.join(ROOT, "sig/redis.rbs"))
  end

  it "declares every method name defined by the shipped Redis sources" do
    source_names = Dir[File.join(@redis_root, "lib/**/*.rb")].flat_map do |path|
      File.read(path).scan(/^\s*def\s+(?:self\.)?([^\s(]+)/).flatten
    end.uniq
    signature_names = @signature.scan(/^\s*def\s+(?:self\??\.)?([^: ]+):/).flatten.uniq

    _(source_names - signature_names).must_be_empty
  end

  it "records a complete reproducible source-to-signature count" do
    coverage = YAML.safe_load_file(File.join(ROOT, "data/coverage.yml"))

    _(coverage.fetch("redis_version")).must_equal(CLIENT_VERSION.to_s)
    _(coverage.fetch("signature_method_declarations")).must_equal coverage.fetch("source_method_definitions")
    _(coverage.fetch("typed_return_declarations")).must_be :>, 0
  end

  it "declares protocol-dependent geospatial replies and the new command families" do
    _(@signature).must_include("type geo_coordinates = [String | Float, String | Float]")
    _(@signature).must_match(/def geopos: .* -> Array\[::Redis::geo_coordinates\?\]$/)
    _(@signature).must_match(/def georadius: .* -> \(::Redis::geo_search_reply \| Integer\)$/)
    if CLIENT_VERSION >= Gem::Version.new("6.0")
      _(@signature).must_match(/def geosearch: .* -> ::Redis::geo_search_reply$/)
      _(@signature).must_match(/def ft_search: .* -> Search::SearchResult$/)
    else
      _(@signature).wont_include("def ft_search:")
      _(@signature).wont_include("def geosearch:")
    end
    if CLIENT_VERSION >= Gem::Version.new("6.1.0")
      _(@signature).must_match(/def sexpire: .* -> Array\[Integer\]$/)
    else
      _(@signature).wont_include("def sexpire:")
    end
  end

  it "reflects the client's NOSCRIPT exception class" do
    declared = @signature.match?(/^\s*class NoScriptError\b/)
    _(declared).must_equal(Redis.const_defined?(:NoScriptError, false))
  end

  it "keeps representative command returns precise" do
    _(@signature).must_match(/def get: .*-> String\?$/)
    _(@signature).must_match(/def incr: .*-> Integer$/)
    _(@signature).must_match(/def sismember: .*-> bool$/)
  end
end
