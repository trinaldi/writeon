module Mutations
  class AddNote < Mutations::BaseMutation
    argument :content, String, required: true, description: 'Note for a journal entry'
    argument :day_id, ID, required: true, description: 'Day ID'

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(day_id:, content:)
      authenticate_user!

      day = current_user.days.find(day_id)
      return failure('Journal not found') unless day.journal

      create_note(day, content)
    rescue Mongoid::Errors::DocumentNotFound
      failure('Day not found')
    end

    private

    def create_note(day, content)
      note = day.journal.notes.build(content: content)
      success = day.save

      {
        day: success ? day : nil,
        errors: success ? [] : note.errors.full_messages
      }
    end

    def failure(message)
      { day: nil, errors: [message] }
    end
  end
end
