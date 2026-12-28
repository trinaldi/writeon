module Mutations
  class UpdateMood < Mutations::BaseMutation
    argument :day_id, ID, required: true
    argument :mood, String, required: true

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(day_id:, mood:)
      authenticate_user!

      day = current_user.days.find(day_id)
      return failure('Mood not found') unless day.mood

      update_mood(day, mood)
    rescue Mongoid::Errors::DocumentNotFound
      failure('Day not found')
    end

    private

    def update_mood(day, mood)
      success = day.mood.update(mood: mood)

      {
        day: success ? day : nil,
        errors: success ? [] : day.mood.errors.full_messages
      }
    end

    def failure(message)
      { day: nil, errors: [message] }
    end
  end
end
