require 'spec_helper'
require 'open3'
require 'rbconfig'

RSpec.describe "examples" do
  lib = File.expand_path('../lib', __dir__)

  Dir[File.expand_path('../examples/*.rb', __dir__)].each do |path|
    it "#{File.basename(path)} prints the output written after __END__" do
      expected = File.read(path)[/^__END__\r?\n(.*)/m, 1]
      output, status = Open3.capture2e(RbConfig.ruby, "-I#{lib}", path)

      expect(status).to be_success
      expect(output.lines.map(&:chomp)).to eq(expected.lines.map(&:chomp))
    end
  end
end
