module Mutations
  class UpdateNote < Mutations::BaseMutation
    argument :content, String, required: false
    argument :day_id, ID, required: true
    argument :note_id, ID, required: true

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(day_id:, note_id:, content: nil)
      authenticate_user!
      return failure('No attributes provided') if content.nil?

      day = current_user.days.find(day_id)
      return failure('Journal not found') unless day.journal

      note = day.journal.notes.find(note_id)

      update_note(day, note, content)
    rescue Mongoid::Errors::DocumentNotFound
      failure('Record not found')
    end

    private

    def update_note(day, note, content)
      success = note.update(content: content)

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
