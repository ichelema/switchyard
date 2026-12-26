require "switchyard"

# Unlike iterate, the action decides when to run the steps: here, once per item it reads.
class ReadCart
  extend Switchyard::Action

  expects :items, :callback
  promises :item

  executed do |ctx|
    ctx.items.each do |item|
      ctx.item = item
      ctx.callback.call(ctx)
    end
  end
end

class NotifyWarehouse
  extend Switchyard::Action

  expects :item, :notices

  executed do |ctx|
    code, quantity = ctx.item
    ctx.notices << "pick #{quantity} x #{code}"
  end
end

class ConfirmOrder
  extend Switchyard::Organizer

  def self.call(items)
    with(:items => items, :notices => []).reduce(with_callback(ReadCart, [NotifyWarehouse]))
  end
end

puts ConfirmOrder.call("ruby" => 2, "ddd" => 1).notices

__END__
pick 2 x ruby
pick 1 x ddd
