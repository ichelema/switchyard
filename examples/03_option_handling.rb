require "switchyard"

COUPONS = { "WELCOME" => 10 }.freeze

def discount(code)
  Switchyard::Option.some?(code).map { |name| Switchyard::Option.some?(COUPONS[name]) }
end

[nil, "WELCOME", "EXPIRED"].each do |code|
  percent = discount(code)
  label = percent.match do
    Some() { |value| "#{value}% off" }
    None() { "no discount" }
  end
  puts "#{code.inspect}: #{label}, pay #{100 - percent.value_or(0)}"
end

__END__
nil: no discount, pay 100
"WELCOME": 10% off, pay 90
"EXPIRED": no discount, pay 100
