# frozen_string_literal: true

module Switchyard
  # Inflection rules for the two transformations that Switchyard needs: the
  # singular of a collection key and the underscored form of a class name.
  #
  # The rules are a copy of the defaults of dry-inflector 1.3.1
  # (https://github.com/dry-rb/dry-inflector), Copyright (c) 2015-2026
  # Hanakai team, released under the MIT License. `spec/inflector_spec.rb`
  # compares the two implementations.
  #
  # @api private
  module Inflector
    # @return [Array<String>] words with the same singular and plural form
    UNCOUNTABLES = %w[
      hovercraft moose deer milk rain Swiss grass equipment information
      rice money species series fish sheep jeans
    ].freeze

    # @return [Array<Array(Regexp, String)>] singular rules, from the highest
    #   priority to the lowest
    SINGULARS = [
      [/(g)eese\z/i, '\1oose'],
      [/(t)eeth\z/i, '\1ooth'],
      [/(f)eet\z/i, '\1oot'],
      [/(s)exes\z/i, '\1ex'],
      [/(c)hildren\z/i, '\1hild'],
      [/(h)umans\z/i, '\1uman'],
      [/(m)en\z/i, '\1an'],
      [/(p)eople\z/i, '\1erson'],
      [/([a-hj-z][aeiou])xes\z/i, '\1x'],
      [/(database)s\z/i, '\1'],
      [/(quiz)zes\z/i, '\1'],
      [/(matr)ices\z/i, '\1ix'],
      [/(vert|ind)ices\z/i, '\1ex'],
      [/(ox)en/i, '\1'],
      [/(alias|status)(?:es)?\z/i, '\1'],
      [/(octop|vir)(?:us|i)\z/i, '\1us'],
      [/(cris|ax|test)(?:is|es)\z/i, '\1is'],
      [/(shoe)s\z/i, '\1'],
      [/(o)es\z/i, '\1'],
      [/(\b|_|-)([eou])ses\z/i, '\1\2se'],
      [/(us)(?:es)?\z/i, '\1'],
      [/([ml])ice\z/i, '\1ouse'],
      [/(x|ch|ss|sh)es\z/i, '\1'],
      [/(ss)\z/i, '\1'],
      [/(m)ovies\z/i, '\1ovie'],
      [/(s)eries\z/i, '\1eries'],
      [/([^aeiouy]|qu)ies\z/i, '\1y'],
      [/(tive)s\z/i, '\1'],
      [/(hive)s\z/i, '\1'],
      [/(ie)ves\z/i, '\1f'],
      [/(ea)ves\z/i, '\1f'],
      [/([lr])ves\z/i, '\1f'],
      [/([^f])ves\z/i, '\1fe'],
      [/(^analy)(sis|ses)\z/i, '\1sis'],
      [/(analy|(b)a|(d)iagno|(p)arenthe|(p)rogno|(s)ynop|(t)he)(sis|ses)\z/i, '\1\2sis'],
      [/([ti])a\z/i, '\1um'],
      [/(n)ews\z/i, '\1ews'],
      [/s\z/i, '']
    ].freeze

    # @return [Regexp] acronyms that {underscore} keeps in one piece
    ACRONYMS = /(?:(?<=([A-Za-z\d]))|\b)(API|CSRF|CSV|DB|HMAC|HTTP|JSON|OpenSSL)(?=\b|[^a-z])/

    # Returns the singular form of a word.
    #
    # @example
    #   Switchyard::Inflector.singularize(:line_items) # => "line_item"
    #   Switchyard::Inflector.singularize("people")    # => "person"
    #
    # @param input [String, Symbol] a plural word
    # @return [String] the singular form
    def self.singularize(input)
      word = input.to_s
      return word if uncountable?(word)

      rule, replacement = SINGULARS.find { |pattern, _| pattern.match?(word) }
      rule ? word.gsub(rule, replacement) : word
    end

    # Returns the underscored path of a class name.
    #
    # @example
    #   Switchyard::Inflector.underscore("Orders::ShipOrder") # => "orders/ship_order"
    #
    # @param input [String] a class name
    # @return [String] the underscored path
    def self.underscore(input)
      input.to_s.gsub('::', '/')
           .gsub(ACRONYMS) { "#{'_' if Regexp.last_match(1)}#{Regexp.last_match(2).downcase}" }
           .gsub(/([[:upper:][:digit:]]+)([[:upper:]][[:lower:]])(?=[[:lower:]])/, '\1_\2')
           .gsub(/([[:lower:][:digit:]])([[:upper:]])/, '\1_\2')
           .tr('-', '_')
           .downcase
    end

    # @param word [String]
    # @return [Boolean] true when the word has no distinct singular form
    def self.uncountable?(word)
      word.match?(/\A[[:space:]]*\z/) ||
        UNCOUNTABLES.include?(word.downcase) ||
        UNCOUNTABLES.include?(word.rpartition(/_|\b(?!\z)/).last.downcase)
    end
    private_class_method :uncountable?
  end
end
