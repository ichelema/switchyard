require "switchyard"

module Quote
  extend Switchyard::Prelude::Result

  PRICES = { "ruby" => 60, "ddd" => 55 }.freeze

  def self.call(line)
    (Success(line) >> method(:parse) >> method(:price))
      .pipe { |result| puts "#{line}: #{result.inspect}" }
  end

  def self.parse(line)
    code, quantity = line.split
    try! { [code, Integer(quantity)] }.map_err { Failure("Bad quantity") }
  end

  def self.price((code, quantity))
    PRICES.key?(code) ? Success(PRICES[code] * quantity) : Failure("Unknown book: #{code}")
  end
end

["ruby 2", "ruby two", "cobol 1"].each { |line| Quote.call(line) }

__END__
ruby 2: Success(120)
ruby two: Failure("Bad quantity")
cobol 1: Failure("Unknown book: cobol")
