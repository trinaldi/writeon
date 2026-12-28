module Mutations
  class AddDay < Mutations::BaseMutation
    argument :date, GraphQL::Types::ISO8601Date, required: false

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(date: nil)
      authenticate_user!

      day = current_user.days.create(date: date)
      success = day.persisted?

      {
        day: success ? day : nil,
        errors: day.errors.full_messages
      }
    end
  end
end
