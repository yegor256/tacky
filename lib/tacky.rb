# frozen_string_literal: true

# SPDX-FileCopyrightText: Copyright (c) 2020-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

# Tacky is a simple decorator of an existing object that makes all of
# its methods cache all values and calculate them only once.
#
# For more information read
# {README}[https://github.com/yegor256/tacky/blob/master/README.md] file.
#
# Author:: Yegor Bugayenko (yegor256@gmail.com)
# Copyright:: Copyright (c) 2020-2026 Yegor Bugayenko
# License:: MIT
class Tacky
  undef_method :send

  STOP = [Numeric, NilClass, TrueClass, FalseClass, Array, Hash, Time, String].freeze

  def initialize(origin, deep: true)
    @origin = origin
    @cache = {}
    @deep = deep
    @mutex = Mutex.new
  end

  def method_missing(mtd, *args)
    @mutex.synchronize do
      key = [
        mtd, args,
        args.last.is_a?(Hash) && Hash.respond_to?(:ruby2_keywords_hash?) && Hash.ruby2_keywords_hash?(args.last)
      ]
      unless @cache.key?(key)
        @cache[key] =
          @origin.__send__(mtd, *args) do |*a|
            yield(*a) if block_given?
          end
        @cache[key] = Tacky.new(@cache[key], deep: @deep) if @deep && STOP.none? { |t| @cache[key].is_a?(t) }
      end
      @cache[key]
    end
  end
  ruby2_keywords(:method_missing) if respond_to?(:ruby2_keywords, true)

  def respond_to?(method, include_private = false)
    @origin.respond_to?(method, include_private)
  end

  def respond_to_missing?(_method, _include_private = false)
    true
  end
end
