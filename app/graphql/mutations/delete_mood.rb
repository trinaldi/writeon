module Mutations
  class DeleteMood < Mutations::BaseMutation
    argument :day_id, ID, required: true

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(day_id:)
      authenticate_user!

      day = current_user.days.find(day_id)
      return failure('Mood not found') unless day.mood

      day.mood.destroy
      { day: day, errors: [] }
    rescue Mongoid::Errors::DocumentNotFound
      failure('Day not found')
    end

    private

    def failure(message)
      { day: nil, errors: [message] }
    end
  end
end
