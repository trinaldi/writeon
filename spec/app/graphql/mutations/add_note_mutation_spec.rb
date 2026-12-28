require 'rails_helper'

describe 'Add Note mutation', type: :request do
  include_context 'with GraphQL Client'

  let!(:day) { create(:day, :with_journal) }
  let(:new_note) { build(:note) }

  let(:query) do
    <<-GRAPHQL
    mutation AddNote($dayId: ID!, $content: String!) {
      addNote(input: { dayId: $dayId, content: $content }) {
        clientMutationId
        errors
        day {
          id
          journal {
            id
            notes {
              id
              content
              happenedAt
            }
          }
        }
      }
    }
    GRAPHQL
  end

  let(:data) { graph_response.dig('data', 'addNote') }

  def post_add_note(authenticated: true, day_id: day.id.to_s, content: new_note.content)
    context = authenticated ? { current_user: day.user } : {}

    post_graph(
      query,
      { dayId: day_id, content: content },
      context: context
    )
  end

  context 'when user is not authenticated' do
    it 'returns a not authenticated error' do
      post_add_note(authenticated: false)

      expect(graph_response.dig('errors', 0, 'message')).to eq('Not authenticated')
    end
  end

  context 'when user is authenticated' do
    context 'when a new note is created' do
      it 'creates the note with the correct content' do
        post_add_note

        expect(day.reload.journal.notes.pluck(:content)).to include(new_note.content)
        expect(data.dig('day', 'journal', 'notes').pluck('content')).to include(new_note.content)
        expect(data['errors']).to be_empty
      end

      it 'sets happened_at automatically' do
        post_add_note

        expect(day.reload.journal.notes.last.happened_at).to be_present
      end
    end

    context 'when user does not own the day' do
      let!(:another_day) { create(:day, :with_journal) }

      it 'does not create a note' do
        post_add_note(day_id: another_day.id.to_s)

        expect(data['note']).to be_nil
        expect(data['errors']).to include('Day not found')
      end
    end

    context 'when note content is blank' do
      it 'returns a validation error' do
        post_add_note(content: '')

        expect(data['note']).to be_nil
        expect(data['errors']).to include("Content can't be blank")
      end
    end

    context 'when day does not exist' do
      it 'returns a day not found error' do
        post_add_note(day_id: 'invalid_id')

        expect(data['note']).to be_nil
        expect(data['errors']).to include('Day not found')
      end
    end

    context 'when journal does not exist' do
      let!(:day) { create(:day) }

      it 'does not create a note' do
        post_add_note

        expect(data['note']).to be_nil
        expect(data['errors']).to include('Journal not found')
      end
    end
  end
end
