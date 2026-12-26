# Error handling

An organizer returns a context. Check `success?` or `failure?` before reading
outputs: a step that would have produced them may not have run.

## Stop on failure

![Actions 1 and 2 succeed, action 3 fails, and action 4 is skipped.](../resources/execution-flow-failed.gif)

`fail!` marks the context as failed, but Ruby keeps executing the current
block. Use `fail_and_return!` when the next line must not run. Otherwise a
later call to `fail!` can even replace the original message and error code.

```ruby
require "switchyard"

class CheckQuantity
  extend Switchyard::Action
  expects :quantity

  executed do |ctx|
    unless ctx.quantity.positive?
      ctx.fail_and_return!("Quantity must be positive", error_code: 1001)
    end
  end
end

class PriceOrder
  extend Switchyard::Action
  expects :quantity, :unit_price
  promises :total

  executed do |ctx|
    ctx.total = ctx.quantity * ctx.unit_price
  end
end

class Quote
  extend Switchyard::Organizer

  def self.call(quantity:, unit_price:)
    with(quantity:, unit_price:).reduce(CheckQuantity, PriceOrder)
  end
end

result = Quote.call(quantity: 0, unit_price: 25)
puts result.message if result.error_code == 1001 # Quantity must be positive
puts result.key?(:total) # false
```

Handle error codes in the caller, not in the next action. Codes stay useful
when [translated messages](configuration.md#localization) change. A missing
required key, by contrast, raises a [contract error](actions.md#input-and-output-keys).

## Stop successfully

![Action 3 skips the remaining actions. Action 4 never runs and the context stays successful.](../resources/execution-flow-skip.gif)

Use `skip_remaining!` when there is no more work to do. For example, an
order may already have a receipt. The action can record the reason without
turning an already completed order into an error.

```ruby
require "switchyard"

class CheckReceipt
  extend Switchyard::Action
  expects :receipt_sent

  executed do |ctx|
    ctx.skip_remaining!("Receipt already sent") if ctx.receipt_sent
  end
end

class IssueReceipt
  extend Switchyard::Organizer

  def self.call(receipt_sent:)
    with(receipt_sent:).reduce(CheckReceipt, execute { |ctx| ctx[:issue] = true })
  end
end

result = IssueReceipt.call(receipt_sent: true)
puts result.success?    # true
puts result.message     # Receipt already sent
puts result.key?(:issue) # false
```

Both skip methods let the current block finish. They differ inside nested
steps such as `iterate` and `reduce_if`:

- `skip_remaining!` skips the rest of the current scope. Inside `iterate`, the
  next item still runs, followed by the steps after the loop.
- `skip_all_remaining!` skips the remaining actions even in outer scopes.

### Skip one row or stop the import

Both calls below encounter a blank row. In the first call the organizer
processes the next row and runs the final step. In the second it skips both.
Inspect the work done, not just `success?`: both calls succeed.

```ruby
require "switchyard"

class CheckRow
  extend Switchyard::Action
  expects :row, :stop_at_blank

  executed do |ctx|
    if ctx.row.empty?
      if ctx.stop_at_blank
        ctx.skip_all_remaining!("End of input")
      else
        ctx.skip_remaining!("Blank row")
      end
    end
  end
end

class ReadRows
  extend Switchyard::Organizer

  def self.call(rows:, stop_at_blank:)
    with(rows:, stop_at_blank:, accepted: [], finished: false).reduce(
      iterate(:rows, [CheckRow, execute { |ctx| ctx[:accepted] << ctx[:row] }]),
      execute { |ctx| ctx[:finished] = true }
    )
  end
end

rows = ["A", "", "B"]
[false, true].each do |stop_at_blank|
  result = ReadRows.call(rows:, stop_at_blank:)
  p [result.success?, result[:accepted], result[:finished]]
end
```

```text
[true, ["A", "B"], true]
[true, ["A"], false]
```

A global skip stops subsequent actions. It doesn't promise to stop the
underlying collection from enumerating items. See the [nested skip specs](../spec/acceptance/skip_all_remaining_spec.rb).

## Roll back work

A rollback is explicit compensation, not a database transaction. Define a
`rolled_back` block for each change you can undo. In an organizer, call
`fail_with_rollback!` to run those blocks in reverse order, starting with
the failing action if it has a handler.

```ruby
require "switchyard"

class ReserveSeat
  extend Switchyard::Action
  expects :seats, :seat

  executed do |ctx|
    ctx.seats << ctx.seat
  end

  rolled_back do |ctx|
    ctx.seats.pop
  end
end

class ConfirmPayment
  extend Switchyard::Action
  expects :paid

  executed do |ctx|
    unless ctx.paid
      if ctx.organized_by
        ctx.fail_with_rollback!("Payment declined")
      else
        ctx.fail_and_return!("Payment declined")
      end
    end
  end
end

class BookSeat
  extend Switchyard::Organizer

  def self.call(seat:, paid:)
    with(seats: [], seat:, paid:).reduce(ReserveSeat, ConfirmPayment)
  end
end

p BookSeat.call(seat: "A1", paid: true).seats  # ["A1"]
p BookSeat.call(seat: "A1", paid: false).seats # []
```

Neither `fail!` nor `fail_and_return!` triggers rollback. Ordinary exceptions
don't trigger it either. The `pop` above undoes one append to a private array.
For a shared booking system, release the specific reservation you created,
not the last reservation in the system.

### Run the same action on its own

Outside an organizer, `fail_with_rollback!` raises
`Switchyard::FailWithRollbackError`: no organizer can catch it and walk back
through the steps. `ConfirmPayment` checks `ctx.organized_by` so it can also
report a decline when called directly. Continue with the classes above:

```ruby
payment = ConfirmPayment.execute(paid: false)
puts payment.failure?       # true
puts payment.message        # Payment declined
puts payment.organized_by.nil? # true

booking = BookSeat.call(seat: "A1", paid: false)
puts booking.failure?       # true
puts booking.message        # Payment declined
p booking.seats             # []
```

Both calls report the decline. Only the second call has a reservation to
undo. See the [rollback specs](../spec/acceptance/rollback_spec.rb) for
repeated steps and actions without handlers.
