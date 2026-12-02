# redis-rbs

Generated RBS signatures for [`redis-rb`](https://github.com/redis/redis-rb).

The installed client determines which signatures you need.

| `redis` | `redis-rbs` |
| --- | --- |
| `>= 6.1.1, < 6.2` | `0.2.0` |
| `6.1.0` | `0.1.2` |
| `>= 6.0.0, < 6.1` | `0.1.1` |
| `5.4.1` | `0.1.4` |
| `5.4.0` | `0.1.3` |

The Redis 6 client defaults to RESP3. The signatures cover both types of geospatial reply when the protocol changes the return value. Availability of newer commands depends on the server version.

## Installation

Choose the client range for your application. Bundler can resolve the matching signatures for that range. For example, with Redis 6.1.1:

```ruby
gem "redis", "~> 6.1.1"
gem "redis-rbs", require: false
```

RBS, Steep and compatible editors discover the `.rbs` files from the installed gem's `sig/` directory. This gem adds no runtime behavior and never opens a Redis connection by itself.

## Generation and coverage

The generator runs RBS's Ruby prototype over every file shipped in `redis` and enriches exact Ruby parameter shapes with the source's YARD parameter and return types. `data/coverage.yml` records the source/signature counts and is checked by the test suite, so a new public or auxiliary method cannot disappear silently.

```sh
bundle install
bundle exec rake generate
bundle exec rake test   # deterministic tests
bundle exec rake        # tests, 100% generator coverage, and rbs validate
bundle exec rake build
```

The coverage gate measures the generator's lines, branches and methods. The shipped gem contains RBS declarations and no Ruby runtime code. The tests check all generated declarations against the source.

Use the same commands from the matching directory under `compat/` to build and validate those packages with their own lockfiles. The release workflow selects the package that matches the version tag.

Generated signatures are committed; consumers do not need the generator or network access.

## License

MIT. Redis and redis-rb names and API facts belong to their respective projects; redis-rb is also distributed under the MIT license.
