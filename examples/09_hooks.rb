require "switchyard"

PRICES = { "ruby" => 60, "ddd" => 55 }.freeze

class ValidateCart
  extend Switchyard::Action

  expects :items

  executed do |ctx|
    ctx.fail_and_return!("The cart is empty") if ctx.items.empty?
  end
end

class PriceCart
  extend Switchyard::Action

  expects :items
  promises :total

  executed do |ctx|
    ctx.total = ctx.items.sum { |code, quantity| PRICES[code] * quantity }
  end
end

class Stopwatch
  def self.call(ctx)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    result = yield
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
    ctx[:slow] << ctx.current_action if elapsed > 1
    result
  end
end

class PlaceOrder
  extend Switchyard::Organizer

  before_actions(->(ctx) { puts "-> #{ctx.current_action}" })
  after_actions(->(ctx) { puts "<- #{ctx.current_action}" })

  def self.call(items)
    with(:items => items, :slow => []).around_each(Stopwatch).reduce(ValidateCart, PriceCart)
  end
end

result = PlaceOrder.call("ruby" => 2)
puts "Total: #{result.total}, slow steps: #{result[:slow].size}"

__END__
-> ValidateCart
<- ValidateCart
-> PriceCart
<- PriceCart
Total: 120, slow steps: 0
