# frozen_string_literal: true

require_relative "test_helper"
require "minitest/mock"
require "stringio"

describe "redis runtime assumptions" do
  it "constructs a lazy client without contacting a server" do
    redis = Redis.new(url: "redis://127.0.0.1:1/0", timeout: 0.01)

    _(redis).must_be_instance_of(Redis)
    _(redis).must_respond_to(:get)
    _(redis).must_respond_to(:xread)
  ensure
    redis&.close
  end

  it "returns string or float coordinates from the client's wire parser" do
    redis = Redis.new
    fixtures = {
      "*2\r\n*2\r\n$4\r\n13.5\r\n$4\r\n38.2\r\n*-1\r\n" => [["13.5", "38.2"], nil],
      "*2\r\n*2\r\n,13.5\r\n,38.2\r\n_\r\n" => [[13.5, 38.2], nil]
    }
    fixtures.each do |wire, expected|
      dispatch = lambda do |command|
        _(command).must_equal([:geopos, "places", ["present", "absent"]])
        buffer = RedisClient::RubyConnection::BufferedIO.new(
          StringIO.new(wire), read_timeout: 1, write_timeout: 1
        )
        RedisClient::RESP3.load(buffer)
      end
      redis.stub(:send_command, dispatch) do
        _(redis.geopos("places", ["present", "absent"])).must_equal(expected)
      end
    end
  ensure
    redis&.close
  end
end
