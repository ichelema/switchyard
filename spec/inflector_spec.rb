require 'spec_helper'

RSpec.describe Switchyard::Inflector do
  plurals = %w[
    items orders users books rows numbers invoices counters lines products customers payments
    accounts records files messages events jobs tasks steps emails notifications documents
    transactions entries categories companies countries cities parties policies queries
    addresses classes processes businesses boxes taxes batches matches branches dishes wishes
    line_items order_lines cart_items user_ids api_keys people men women children mice geese
    feet teeth oxen data media criteria phenomena analyses crises theses indices matrices
    vertices leaves wolves knives lives shelves halves wives heroes potatoes tomatoes echoes
    statuses buses aliases viruses quizzes series species sheep fish news equipment information
    money movies shoes axes houses cases databases purchases responses releases humans sexes
    order_people blog_posts item person
  ]
  class_names = %w[
    PaymentGateway::CaptureFunds Welcome NormalizeName Api::V1::UsersController A::B::C
    HTTPClient APIClient JSONParser CSVImport DBMigration OpenSSLWrapper HMACSigner CSRFToken
    SendSMS IOHandler MyXMLHTTPRequest S3Uploader RESTClient GraphQLQuery OAuthToken
    ValidateUserID HTMLToPDF PDF FooBAR User2FA UTF8Encoder WithACL X Step1 Step10Runner
    ImportCSV FetchJSON CallAPI UseDB ParseJSONFile ReadCSVRows V2::CreateOrder Orders::V10::Ship
  ]

  describe '.singularize' do
    it 'returns the singular of regular, irregular and uncountable words' do
      expected = {
        'items' => 'item', 'line_items' => 'line_item', 'categories' => 'category',
        'addresses' => 'address', 'people' => 'person', 'children' => 'child',
        'statuses' => 'status', 'indices' => 'index', 'series' => 'series', 'sheep' => 'sheep'
      }

      actual = expected.keys.to_h { |word| [word, described_class.singularize(word)] }

      expect(actual).to eq(expected)
    end

    it 'accepts a symbol and returns a string' do
      expect(described_class.singularize(:invoices)).to eq('invoice')
    end

    it 'returns a word without a plural ending as it is' do
      expect(described_class.singularize('datum')).to eq('datum')
    end
  end

  describe '.underscore' do
    it 'returns the path of a class name and keeps the acronyms in one piece' do
      expected = {
        'Welcome' => 'welcome',
        'PaymentGateway::CaptureFunds' => 'payment_gateway/capture_funds',
        'HTTPClient' => 'http_client',
        'OpenSSLWrapper' => 'openssl_wrapper',
        'ParseJSONFile' => 'parse_json_file'
      }

      actual = expected.keys.to_h { |name| [name, described_class.underscore(name)] }

      expect(actual).to eq(expected)
    end
  end

  # The rules are a copy of dry-inflector 1.3.1, which requires Ruby >= 3.2:
  # the Gemfile installs it only there.
  context 'with dry-inflector 1.3.1, the source of the rules' do
    reference = begin
      require 'dry/inflector'
      Dry::Inflector.new if Dry::Inflector::VERSION == '1.3.1'
    rescue LoadError
      nil
    end

    before { skip 'dry-inflector 1.3.1 is not installed' unless reference }

    it "returns the same singular for #{plurals.size} words" do
      expect(plurals.to_h { |word| [word, described_class.singularize(word)] })
        .to eq(plurals.to_h { |word| [word, reference.singularize(word)] })
    end

    it "returns the same path for #{class_names.size} class names" do
      expect(class_names.to_h { |name| [name, described_class.underscore(name)] })
        .to eq(class_names.to_h { |name| [name, reference.underscore(name)] })
    end
  end
end
