require "switchyard"

class Checkout
  extend Switchyard::Organizer

  def self.call(order)
    with(order).reduce(steps)
  end

  def self.steps
    [
      reduce_if(->(ctx) { ctx[:coupon] }, [execute(->(ctx) { ctx[:total] -= 10 })]),
      reduce_if_else(->(ctx) { ctx[:total] >= 100 },
                     [add_to_context(:shipping => "free")],
                     [add_to_context(:shipping => "standard")]),
      reduce_case(:value => :payment,
                  :when => { :card => [add_to_context(:paid_with => "card")],
                             :paypal => [add_to_context(:paid_with => "PayPal")] },
                  :else => [execute(->(ctx) { ctx.fail!("Cannot pay by #{ctx[:payment]}") })])
    ]
  end
end

orders = [
  { :total => 120, :coupon => true, :payment => :card },
  { :total => 40, :payment => :paypal },
  { :total => 40, :payment => :cheque }
]

orders.each do |order|
  result = Checkout.call(order)
  if result.success?
    puts "Pay #{result[:total]} by #{result[:paid_with]}, #{result[:shipping]} shipping"
  else
    puts result.message
  end
end

__END__
Pay 110 by card, free shipping
Pay 40 by PayPal, standard shipping
Cannot pay by cheque
