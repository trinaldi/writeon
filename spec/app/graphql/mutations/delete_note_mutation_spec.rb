require 'rails_helper'

describe 'Delete Note mutation', type: :request do
  include_context 'with GraphQL Client'

  let!(:day) { create(:day, :with_journal) }
  let(:note) { day.journal.notes.first }

  let(:query) do
    <<-GRAPHQL
      mutation DeleteNote($dayId: ID!, $noteId: ID!) {
        deleteNote(input: {
          dayId: $dayId,
          noteId: $noteId
        }) {
          clientMutationId
          errors
          day {
            id
            journal {
              id
              notes {
                id
                content
              }
            }
          }
        }
      }
    GRAPHQL
  end

  let(:data) { graph_response.dig('data', 'deleteNote') }

  def post_delete_note(authenticated: true, day_id: day.id.to_s, note_id: note.id.to_s)
    context = authenticated ? { current_user: day.user } : {}
    post_graph(
      query,
      { dayId: day_id, noteId: note_id },
      context: context
    )
  end

  context 'when user is not authenticated' do
    it 'returns a not authenticated error' do
      post_delete_note(authenticated: false)

      expect(graph_response.dig('errors', 0, 'message')).to eq('Not authenticated')
    end
  end

  context 'when user is authenticated' do
    context 'when a note is deleted' do
      it 'removes the note from the journal' do
        note_id = note.id.to_s

        post_delete_note

        expect(day.reload.journal.notes.where(id: note_id)).to be_empty
        expect(data.dig('day', 'journal', 'notes').pluck('id')).not_to include(note_id)
        expect(data['errors']).to be_empty
      end
    end

    context 'when user does not own the day' do
      it 'does not delete the note' do
        another_day = create(:day, :with_journal)
        original_content = note.content

        post_delete_note(day_id: another_day.id.to_s)

        expect(note.reload.content).to eq(original_content)
        expect(data['day']).to be_nil
        expect(data['errors']).to include('Record not found')
      end
    end

    context 'when day does not exist' do
      it 'returns a record not found error' do
        post_delete_note(day_id: 'invalid_id')

        expect(data['day']).to be_nil
        expect(data['errors']).to include('Record not found')
      end
    end

    context 'when note does not exist' do
      it 'returns a record not found error' do
        post_delete_note(note_id: BSON::ObjectId.new.to_s)

        expect(data['day']).to be_nil
        expect(data['errors']).to include('Record not found')
      end
    end

    context 'when journal does not exist' do
      let!(:day) { create(:day) }

      it 'returns a journal not found error' do
        post_delete_note(note_id: BSON::ObjectId.new.to_s)

        expect(data['day']).to be_nil
        expect(data['errors']).to include('Journal not found')
      end
    end
  end
end
