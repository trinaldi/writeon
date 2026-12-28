require 'rails_helper'

describe 'Update Note mutation', type: :request do
  include_context 'with GraphQL Client'

  let!(:day) { create(:day, :with_journal) }
  let(:note) { day.journal.notes.first }
  let(:new_content) { 'Updated note content' }

  let(:query) do
    <<-GRAPHQL
      mutation UpdateNote($dayId: ID!, $noteId: ID!, $content: String) {
        updateNote(input: {
          dayId: $dayId,
          noteId: $noteId,
          content: $content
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

  let(:data) { graph_response.dig('data', 'updateNote') }

  def post_update_note(authenticated: true, day_id: day.id.to_s,
                       note_id: nil, content: new_content)
    context = authenticated ? { current_user: day.user } : {}
    post_graph(
      query,
      { dayId: day_id, noteId: note_id || note.id.to_s, content: content },
      context: context
    )
  end

  context 'when user is not authenticated' do
    it 'returns a not authenticated error' do
      post_update_note(authenticated: false)

      expect(graph_response.dig('errors', 0, 'message')).to eq('Not authenticated')
    end
  end

  context 'when user is authenticated' do
    context 'when a note is updated' do
      it 'updates the note content' do
        post_update_note

        expect(note.reload.content).to eq(new_content)
        expect(data.dig('day', 'journal', 'notes').find { |item| item['id'] == note.id.to_s }['content'])
          .to eq(new_content)
        expect(data['errors']).to be_empty
      end
    end

    context 'when user does not own the day' do
      it 'does not update the note' do
        another_day = create(:day, :with_journal)
        original_content = note.content

        post_update_note(day_id: another_day.id.to_s)

        expect(note.reload.content).to eq(original_content)
        expect(data['day']).to be_nil
        expect(data['errors']).to include('Record not found')
      end
    end

    context 'when no attributes are provided' do
      it 'returns an error' do
        post_update_note(content: nil)

        expect(data['day']).to be_nil
        expect(data['errors']).to include('No attributes provided')
      end
    end

    context 'when note content is blank' do
      it 'returns a validation error' do
        post_update_note(content: '')

        expect(data['day']).to be_nil
        expect(data['errors']).to include("Content can't be blank")
      end
    end

    context 'when day does not exist' do
      it 'returns a record not found error' do
        post_update_note(day_id: 'invalid_id')

        expect(data['day']).to be_nil
        expect(data['errors']).to include('Record not found')
      end
    end

    context 'when note does not exist' do
      it 'returns a record not found error' do
        post_update_note(note_id: BSON::ObjectId.new.to_s)

        expect(data['day']).to be_nil
        expect(data['errors']).to include('Record not found')
      end
    end

    context 'when journal does not exist' do
      let!(:day) { create(:day) }

      it 'returns a journal not found error' do
        post_update_note(note_id: BSON::ObjectId.new.to_s)

        expect(data['day']).to be_nil
        expect(data['errors']).to include('Journal not found')
      end
    end
  end
end
