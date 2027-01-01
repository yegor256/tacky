# frozen_string_literal: true

# SPDX-FileCopyrightText: Copyright (c) 2020-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

require 'minitest/autorun'
require_relative '../lib/tacky'

# Tacky test.
# Author:: Yegor Bugayenko (yegor256@gmail.com)
# Copyright:: Copyright (c) 2020-2026 Yegor Bugayenko
# License:: MIT
class TackyTest < Minitest::Test
  def test_wraps_simple_object
    foo = Object.new
    def foo.value
      @calls = (@calls || 0) + 1
    end
    bar = Tacky.new(foo)
    first = bar.value
    10.times do
      assert_equal(bar.value, first)
    end
  end

  def test_passes_hash_args
    foo = Object.new
    def foo.value(one, two:)
      [one, two, @calls = (@calls || 0) + 1]
    end
    bar = Tacky.new(foo)
    first = bar.value(42, two: 1)
    10.times do
      assert_equal(bar.value(42, two: 1), first)
      refute_equal(bar.value(777, two: 1), first)
      refute_equal(bar.value(42, two: 555), first)
    end
  end

  def test_passes_hash_as_arg
    foo = Object.new
    def foo.value(one, two)
      [one, two, @calls = (@calls || 0) + 1]
    end
    bar = Tacky.new(foo)
    first = bar.value(42, { a: 22 })
    10.times do
      assert_equal(bar.value(42, { a: 22 }), first)
      refute_equal(bar.value(42, { a: 23 }), first)
      refute_equal(bar.value(43, { a: 22 }), first)
    end
  end

  def test_passes_hash_as_first_arg
    foo = Object.new
    def foo.value(one, two)
      [one, two, @calls = (@calls || 0) + 1]
    end
    bar = Tacky.new(foo)
    first = bar.value({ a: 22 }, 42)
    10.times do
      assert_equal(bar.value({ a: 22 }, 42), first)
      refute_equal(bar.value({ a: 23 }, 42), first)
      refute_equal(bar.value({ a: 22 }, 43), first)
    end
  end

  def test_passes_two_hash_args
    foo = Object.new
    def foo.value(one, two, three:, four: 4)
      [one, two, three, four, @calls = (@calls || 0) + 1]
    end
    bar = Tacky.new(foo)
    first = bar.value(42, 43, three: 1, four: 1)
    10.times do
      assert_equal(bar.value(42, 43, three: 1, four: 1), first)
      refute_equal(bar.value(42, 43, three: 1, four: 555), first)
      refute_equal(bar.value(42, 43, three: 555, four: 1), first)
    end
  end

  def test_passes_default_hash_args
    foo = Object.new
    def foo.value(one, two: 42)
      [one, two, @calls = (@calls || 0) + 1]
    end
    bar = Tacky.new(foo)
    first = bar.value(42)
    10.times do
      assert_equal(bar.value(42), first)
      refute_equal(bar.value(0), first)
    end
  end

  def test_passes_one_default_hash_args
    foo = Object.new
    def foo.value(one: 42)
      [one, @calls = (@calls || 0) + 1]
    end
    bar = Tacky.new(foo)
    first = bar.value
    assert_equal(bar.value, first)
    refute_equal(bar.value(one: 44), first)
  end

  def test_passes_default_args
    foo = Object.new
    def foo.value(one = 42)
      [one, @calls = (@calls || 0) + 1]
    end
    bar = Tacky.new(foo)
    first = bar.value
    assert_equal(bar.value, first)
    refute_equal(bar.value(7), first)
  end

  def test_deep_caching
    foo = Object.new
    def foo.child
      calls = @calls = (@calls || 0) + 1
      bar = Object.new
      bar.define_singleton_method(:value) { calls }
      bar
    end
    bar = Tacky.new(foo, deep: true)
    first = bar.child.value
    assert_kind_of(Numeric, first)
    assert_equal(bar.child.value, first)
  end

  def test_stops_on_string
    foo = Object.new
    def foo.value
      'hello'
    end
    bar = Tacky.new(foo)
    assert_kind_of(String, bar.value)
  end

  def test_wraps_void_returning_methods
    foo = Class.new do
      attr_reader :done
      def initialize
        @done = 0
      end
      def touch
        @done += 1
      end
    end.new
    bar = Tacky.new(foo)
    bar.touch
    bar.touch
    assert_equal(1, foo.done)
  end

  def test_diff_methods_by_params
    foo = Object.new
    def foo.value(val)
      val
    end
    bar = Tacky.new(foo)
    assert_equal(5, bar.value(5))
    assert_equal(10, bar.value(10))
  end

  def test_diff_methods_by_hash_params
    foo = Object.new
    def foo.value(*)
      @calls = (@calls || 0) + 1
    end
    bar = Tacky.new(foo)
    assert_equal(bar.value(val: 5), bar.value(val: 5))
    assert_equal(bar.value(val: 10), bar.value(val: 10))
    assert_equal(bar.value(val: true), bar.value(val: true))
  end

  def test_preserves_empty_positional_hash
    foo = Object.new
    def foo.value(hash)
      hash
    end
    assert_equal({}, Tacky.new(foo).value({}))
  end

  def test_passes_optional_positionals_before_keywords
    foo = Object.new
    def foo.value(one, two = 0, three: 3)
      [one, two, three]
    end
    bar = Tacky.new(foo)
    assert_equal([1, 2, 3], bar.value(1, 2))
    assert_equal([1, { x: 1 }, 3], bar.value(1, { x: 1 }, three: 3))
    assert_equal([1, 2, 4], bar.value(1, 2, three: 4))
  end

  if Integer(RUBY_VERSION.split('.').first, 10) >= 3
    def test_passes_optional_hash_without_keywords
      foo = Object.new
      def foo.value(one, two = 0, three: 3)
        [one, two, three]
      end
      assert_equal([1, { x: 1 }, 3], Tacky.new(foo).value(1, { x: 1 }))
    end
  end

  def test_separates_hash_and_keywords
    foo = Object.new
    def foo.value(one = {}, **opts)
      [one, opts, Object.new]
    end
    bar = Tacky.new(foo)
    positional = bar.value({ x: 1 })
    keywords = bar.value(x: 1)
    assert_equal([foo.value({ x: 1 })[0, 2], foo.value(x: 1)[0, 2]], [positional[0, 2], keywords[0, 2]])
    refute_same(positional, keywords) if Hash.respond_to?(:ruby2_keywords_hash?)
    assert_equal([true, true], [positional.equal?(bar.value({ x: 1 })), keywords.equal?(bar.value(x: 1))])
  end

  def test_passes_rest_and_keyword_rest
    foo = Object.new
    def foo.value(*items, **opts)
      [items, opts]
    end
    bar = Tacky.new(foo)
    assert_equal([[1, { x: 1 }], { y: 2 }], bar.value(1, { x: 1 }, y: 2))
    assert_equal([[1, 2], {}], bar.value(1, 2))
  end
end
