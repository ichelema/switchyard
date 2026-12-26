require "switchyard"

class ResolveDiscount
  include Switchyard::Prelude

  COUPONS = {
    "WELCOME" => { :percent => 10, :expires => 2030 },
    "SPRING" => { :percent => 20, :expires => 2020 }
  }.freeze

  def call(code, total, year)
    in_sequence do
      get(:coupon) { lookup(code) }
      and_then { coupon[:expires] >= year ? Success(coupon) : Failure("#{code} expired") }
      let(:saving) { total * coupon[:percent] / 100 }
      observe { puts "#{code}: saving #{saving}" }
      and_yield { Success(total - saving) }
    end
  end

  def lookup(code)
    COUPONS.key?(code) ? Success(COUPONS[code]) : Failure("#{code} not found")
  end
end

%w[WELCOME SPRING SUMMER].each do |code|
  p ResolveDiscount.new.call(code, 200, 2026)
end

__END__
WELCOME: saving 20
Success(180)
Failure("SPRING expired")
Failure("SUMMER not found")
