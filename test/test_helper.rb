ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    parallelize(workers: 1)

    def creer_chantier(**attrs)
      Chantier.create!({ nom: "Chantier test", type_ouvrage: "ehpad" }.merge(attrs))
    end
  end
end
