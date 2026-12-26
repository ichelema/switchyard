# frozen_string_literal: true

module Switchyard
  module Organizer
    # Runs an action that triggers a set of steps through a callback.
    #
    # The action is executed once and finds a callable under
    # `ctx.callback`: each `ctx.callback.call(ctx)` runs the steps.
    # Supports up to two nested levels.
    #
    # @example
    #   with_callback(ReadRows, [ParseRow, SaveRow])
    #
    class WithCallback
      extend ScopedReducable

      # Builds a lambda that installs the callback, runs the action, and
      # restores any previous callback.
      #
      # @param organizer [Module] the owning organizer
      # @param action [Class] an action (extending {Action}) that calls
      #   `ctx.callback`
      # @param steps [Array<Class, Proc>] actions run by each callback call
      # @return [Proc] callable step
      def self.run(organizer, action, steps)
        ->(ctx) do
          return ctx if ctx.stop_processing?

          # This will only allow 2 level deep nesting of callbacks
          previous_callback = ctx[:callback]

          ctx[:callback] = ->(context) do
            ctx = scoped_reduce(organizer, context, steps)
            ctx
          end

          ctx = action.execute(ctx)
          ctx[:callback] = previous_callback

          ctx
        end
      end
    end
  end
end
