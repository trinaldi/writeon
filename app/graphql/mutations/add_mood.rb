module Mutations
  class AddMood < Mutations::BaseMutation
    argument :day_id, ID, required: true, description: 'Day ID'
    argument :mood, String, required: true, description: 'Current Mood'

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(mood:, day_id:)
      authenticate_user!

      day = current_user.days.find(day_id)
      mood_record = day.build_mood(mood: mood)
      success = day.save

      {
        day: success ? day : nil,
        errors: success ? [] : mood_record.errors.full_messages
      }
    rescue Mongoid::Errors::DocumentNotFound
      { day: nil, errors: ['Day not found'] }
    end
  end
end
