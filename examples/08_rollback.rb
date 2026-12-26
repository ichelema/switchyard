require "switchyard"

class ReserveStock
  extend Switchyard::Action

  expects :stock, :code, :quantity

  executed do |ctx|
    ctx.stock[ctx.code] -= ctx.quantity
  end

  rolled_back do |ctx|
    ctx.stock[ctx.code] += ctx.quantity
  end
end

class ChargeCard
  extend Switchyard::Action

  expects :card

  executed do |ctx|
    ctx.fail_with_rollback!("Card declined") if ctx.card == "expired"
  end
end

class PlaceOrder
  extend Switchyard::Organizer

  def self.call(order)
    with(order).reduce(ReserveStock, ChargeCard)
  end
end

stock = { "ruby" => 5 }

%w[valid expired].each do |card|
  result = PlaceOrder.call(:stock => stock, :code => "ruby", :quantity => 2, :card => card)
  outcome = result.success? ? "paid" : result.message
  puts "#{card} card: #{outcome}, stock #{stock['ruby']}"
end

__END__
valid card: paid, stock 3
expired card: Card declined, stock 3
