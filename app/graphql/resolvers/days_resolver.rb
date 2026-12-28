module Resolvers
  class DaysResolver < BaseResolver
    type Types::DayType.connection_type, null: false

    def resolve
      authenticate_user!

      current_user.days.order_by(date: :desc)
    end
  end
end
