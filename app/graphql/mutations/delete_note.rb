module Mutations
  class DeleteNote < Mutations::BaseMutation
    argument :day_id, ID, required: true
    argument :note_id, ID, required: true

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(day_id:, note_id:)
      authenticate_user!

      day = current_user.days.find(day_id)
      return failure('Journal not found') unless day.journal

      note = day.journal.notes.find(note_id)
      note.destroy

      { day: day, errors: [] }
    rescue Mongoid::Errors::DocumentNotFound
      failure('Record not found')
    end

    private

    def failure(message)
      { day: nil, errors: [message] }
    end
  end
end
