require 'rails_helper'

describe 'Add Journal to day mutation', type: :request do
  include_context 'with GraphQL Client'

  let!(:day) { create(:day) }
  let(:my_journal) { build(:journal) }

  let(:query) do
    <<-GRAPHQL
    mutation AddJournal($dayId: ID!, $content: String!) {
      addJournal(input: { dayId: $dayId, content: $content }) {
        clientMutationId
        errors
        journal {
          id
          content
        }
      }
    }
    GRAPHQL
  end

  let(:data) { graph_response['data']['addJournal'] }

  def post_add_journal(authenticated: true, day_id: day.id.to_s, content: my_journal.content)
    context = authenticated ? { current_user: day.user } : {}

    post_graph(
      query,
      { dayId: day_id, content: content },
      context: context
    )
  end

  context 'when user is not authenticated' do
    it 'returns a not authenticated error' do
      post_add_journal(authenticated: false)

      expect(graph_response['errors'].first['message']).to eq('Not authenticated')
    end
  end

  context 'when user is authenticated' do
    context 'when a new journal is created' do
      it 'creates with the correct day and content' do
        post_add_journal

        expect(day.reload.journal.content).to eq(my_journal.content)
        expect(data['journal']['content']).to eq(my_journal.content)
        expect(data['errors']).to be_empty
      end
    end

    context 'when user does not own the day' do
      let!(:another_day) { create(:day) }

      it 'does not create a new journal' do
        post_add_journal(day_id: another_day.id.to_s)

        expect(data['journal']).to be_nil
        expect(data['errors']).to include('Day not found')
      end
    end

    context 'when journal content is blank' do
      it 'returns a validation error' do
        post_add_journal(content: '')

        expect(data['journal']).to be_nil
        expect(data['errors']).to include("Content can't be blank")
      end
    end

    context 'when day does not exist' do
      it 'returns a day not found error' do
        post_add_journal(day_id: 'invalid_id')

        expect(data['journal']).to be_nil
        expect(data['errors']).to include('Day not found')
      end
    end

    context 'when day already has a journal' do
      let!(:day) { create(:day, journal: { content: 'Old content' }) }

      it 'updates the existing embedded journal' do
        post_add_journal(content: 'Something awful')

        expect(day.reload.journal.content).to eq('Something awful')
        expect(data['journal']['content']).to eq('Something awful')
        expect(data['errors']).to be_empty
      end
    end
  end
end
