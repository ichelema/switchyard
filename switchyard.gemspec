require File.expand_path('../lib/switchyard/version', __FILE__)

Gem::Specification.new do |gem|
  gem.authors       = ["Boscolo Michele"]
  gem.email         = ["miboscol@gmail.com"]
  gem.description   = %q{Switchyard combines the Organizer/Action/Context pattern of LightService with functional programming constructs (Result/Option monads, pattern matching) inspired by Deterministic: complex workflows are organized into small single-purpose actions with functional error handling.}
  gem.summary       = %q{A service skeleton with an emphasis on simplicity with a pinch of functional programming}
  gem.homepage      = "https://switchyard.it"
  gem.license       = "MIT"
  gem.metadata      = {
    "documentation_uri" => "https://ichelema.github.io/switchyard/",
    "source_code_uri"   => "https://github.com/ichelema/switchyard",
    "changelog_uri"     => "https://github.com/ichelema/switchyard/blob/master/CHANGELOG.md"
  }

  # Only what the user of the gem needs. RubyDoc.info reads .yardopts
  gem.files         = `git ls-files lib docs .yardopts README.md CHANGELOG.md LICENSE`.split($\)
  gem.name          = "switchyard"
  gem.require_paths = ["lib"]
  gem.version       = Switchyard::VERSION
  gem.required_ruby_version = '>= 3.1.0'

  # logger is no longer a default gem since Ruby 3.5/4.0: without this
  # declaration `require 'logger'` fails under Bundler
  gem.add_runtime_dependency("logger", "~> 1.5")

  # i18n is optional at runtime: the I18n adapter is used only if the
  # host application loads the gem (see Configuration)
  gem.add_development_dependency("i18n", "~> 1.8", ">= 1.8.11")
  gem.add_development_dependency("rake", "~> 13.0")
  gem.add_development_dependency("rspec", "~> 3.13")
  gem.add_development_dependency("simplecov", "~> 0.22")
  gem.add_development_dependency("simplecov-cobertura", "~> 3.0")
  gem.add_development_dependency("rubocop", "~> 1.75")
  gem.add_development_dependency("rubocop-performance", "~> 1.20")
  gem.add_development_dependency("rubocop-thread_safety", "~> 0.7.3")
  gem.add_development_dependency("solargraph", "~> 0.50")
end
