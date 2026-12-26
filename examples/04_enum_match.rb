require "switchyard"

OrderStatus = Switchyard.enum do
  Pending()
  Confirmed(:id)
  Shipped(:id, :tracking)
  Failed(:reason)
end

Switchyard.impl(OrderStatus) do
  def label
    match do
      Pending() { "waiting for payment" }
      Confirmed() { |id| "order #{id} confirmed" }
      Shipped() { |id, tracking| "order #{id} shipped, tracking #{tracking}" }
      Failed() { |reason| "failed: #{reason}" }
    end
  end
end

statuses = [OrderStatus.Pending, OrderStatus.Confirmed(7), OrderStatus.Shipped(7, "ZX-42"),
            OrderStatus.Failed("card declined")]
statuses.each { |status| puts status.label }

begin
  OrderStatus.Pending.match do
    Pending() { "pending" }
    Confirmed() { "confirmed" }
    Shipped() { "shipped" }
  end
rescue Switchyard::Enum::MatchError => e
  puts e.message
end

__END__
waiting for payment
order 7 confirmed
order 7 shipped, tracking ZX-42
failed: card declined
Match is non-exhaustive, [:Failed] not covered
