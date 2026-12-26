require "switchyard"

PRICES = { "ruby" => 60, "ddd" => 55 }.freeze

class ValidateCart
  extend Switchyard::Action

  expects :items

  executed do |ctx|
    ctx.fail_and_return!("The cart is empty") if ctx.items.empty?

    unknown = ctx.items.keys - PRICES.keys
    ctx.fail_and_return!("Unknown book: #{unknown.first}") if unknown.any?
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

class PlaceOrder
  extend Switchyard::Organizer

  def self.call(items)
    with(:items => items).reduce(ValidateCart, PriceCart)
  end
end

[{ "ruby" => 2, "ddd" => 1 }, {}, { "cobol" => 1 }].each do |items|
  result = PlaceOrder.call(items)
  puts result.success? ? "Total: #{result.total}" : "Failed: #{result.message}"
end

__END__
Total: 175
Failed: The cart is empty
Failed: Unknown book: cobol
