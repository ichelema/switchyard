# frozen_string_literal: true

module Switchyard
  # Global configuration for Switchyard.
  #
  # Controls logging, message localisation, and the locale used for
  # success/failure messages. All accessors are class-level setters;
  # configure at boot time before any action runs.
  #
  # @example
  #   Switchyard::Configuration.logger = Rails.logger
  #   Switchyard::Configuration.locale = :it
  #
  # @see LocalizationAdapter
  # @see I18n::LocalizationAdapter
  class Configuration
    class << self
      # Sets the logger used across all organizers and actions.
      #
      # @param value [Logger, nil] a logger instance, or `nil` for no log
      attr_writer :logger

      # Sets the localisation adapter for success/failure messages.
      #
      # @param value [#success, #failure] an adapter instance
      attr_writer :localization_adapter

      # Sets the locale for localised messages.
      #
      # @param value [Symbol] locale name (e.g. `:en`, `:it`)
      attr_writer :locale

      # Returns the current logger.
      #
      # Defaults to a `Logger` writing to `nil` at `WARN` level.
      #
      # @return [Logger, nil]
      def logger
        instance_variable_defined?(:@logger) ? @logger : default_logger
      end

      # Returns the logger in use until the application sets one. It writes
      # nowhere, so the organizers don't prepare a log for it.
      #
      # @api private
      # @return [Logger]
      def default_logger
        @default_logger ||= Logger.new(nil).tap { |logger| logger.level = Logger::WARN }
      end

      # Returns the current localisation adapter.
      #
      # Auto-selects at first call: if the host application has loaded
      # `::I18n`, a {I18n::LocalizationAdapter} is returned; otherwise
      # the built-in {LocalizationAdapter} (hash-based) is used.
      #
      # @return [LocalizationAdapter, I18n::LocalizationAdapter]
      def localization_adapter
        # The i18n gem is not a dependency: the I18n adapter is picked only
        # when the constant has already been loaded by the host application
        @localization_adapter ||= if Module.const_defined?('I18n')
                                    Switchyard::I18n::LocalizationAdapter.new
                                  else
                                    LocalizationAdapter.new
                                  end
      end

      # Returns the current locale.
      #
      # @return [Symbol] defaults to `:en`
      def locale
        @locale ||= :en
      end
    end
  end
end
