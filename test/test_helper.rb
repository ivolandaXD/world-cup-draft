ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

Dir[Rails.root.join("test/support/**/*.rb")].sort.each { |file| require file }

module ActiveSupport
  class TestCase
    # Serial tests avoid flaky pg connection issues with parallel workers on some environments.
    parallelize(workers: 1)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    include DraftCompletedRoomHelper
    include CompletedTournamentHelper
    include RoomTestHelpers
    include FormationSlotTestHelper

    setup do
      FootballPlayerTestPool.ensure!
    end
  end
end
