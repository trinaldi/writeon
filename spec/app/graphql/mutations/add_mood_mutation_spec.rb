require 'rails_helper'

describe 'Mood Mutation', type: :request do
  include_context 'with GraphQL Client'

  let!(:day) { create(:day) }
  let(:new_mood) { build(:mood) }

  let(:query) do
    <<-GRAPHQL
    mutation AddMood($mood: String!, $dayId: ID!) {
      addMood(input: { mood: $mood, dayId: $dayId }) {
        clientMutationId
        errors
        day {
          id
          date
          mood {
            id
            mood
          }
        }
      }
    }
    GRAPHQL
  end

  def post_add_mood(authenticated: true, day_id: day.id.to_s)
    context = authenticated ? { current_user: day.user } : {}

    post_graph(
      query,
      { mood: new_mood.mood, dayId: day_id },
      context: context
    )
  end

  context 'when user is not authenticated' do
    it 'returns a not authenticated error' do
      post_add_mood(authenticated: false)

      expect(graph_response['errors'].first['message']).to eq('Not authenticated')
    end
  end

  context 'when user is authenticated' do
    it 'creates a mood' do
      post_add_mood

      expect(day.reload.mood.mood).to eq(new_mood.mood)
      expect(graph_response['data']['addMood']['errors']).to be_empty
    end

    context 'when day is not found' do
      it 'returns an error' do
        post_add_mood(day_id: 'invalid_id')

        expect(graph_response['data']['addMood']['errors']).to include('Day not found')
        expect(graph_response['data']['addMood']['day']).to be_nil
      end
    end
  end
end
