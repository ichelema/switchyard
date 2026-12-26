require "switchyard"

STOCK = { "ruby" => 3, "ddd" => 0, "tdd" => 5, "sql" => 1 }.freeze

class CheckStock
  extend Switchyard::Action

  expects :item, :missing

  executed do |ctx|
    code, quantity = ctx.item
    ctx.missing << code if STOCK.fetch(code, 0) < quantity
  end
end

class PackParcel
  extend Switchyard::Action

  expects :queue, :parcels

  executed do |ctx|
    ctx.parcels << ctx.queue.shift(2)
  end
end

class PrepareOrder
  extend Switchyard::Organizer

  def self.call(items)
    with(:items => items, :missing => [], :parcels => []).reduce(
      iterate(:items, [CheckStock]),
      execute(->(ctx) { ctx[:queue] = ctx[:items].keys - ctx[:missing] }),
      reduce_until(->(ctx) { ctx[:queue].empty? }, [PackParcel])
    )
  end
end

result = PrepareOrder.call("ruby" => 2, "ddd" => 1, "tdd" => 1, "sql" => 1)
puts "Missing: #{result.missing.join(', ')}"
puts "Parcels: #{result.parcels.map { |parcel| parcel.join('+') }.join(' | ')}"

__END__
Missing: ddd
Parcels: ruby+tdd | sql
