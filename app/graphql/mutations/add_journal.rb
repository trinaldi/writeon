module Mutations
  class AddJournal < Mutations::BaseMutation
    argument :content, String, required: true
    argument :day_id, ID, required: true, description: 'Day ID'

    field :errors, [String], null: false
    field :journal, Types::JournalType, null: true

    def resolve(day_id:, content:)
      authenticate_user!

      day = current_user.days.find(day_id)

      journal = day.journal || day.build_journal
      journal.content = content

      success = day.save

      { journal: success ? journal : nil, errors: success ? [] : journal.errors.full_messages }
    rescue Mongoid::Errors::DocumentNotFound
      { journal: nil, errors: ['Day not found'] }
    end
  end
end
