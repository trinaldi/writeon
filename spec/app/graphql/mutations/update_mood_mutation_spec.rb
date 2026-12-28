require 'rails_helper'

describe 'Update Mood mutation', type: :request do
  include_context 'with GraphQL Client'

  let!(:day) { create(:day, :with_mood) }
  let(:new_mood) { 'very_good' }

  let(:query) do
    <<-GRAPHQL
      mutation UpdateMood($dayId: ID!, $mood: String!) {
        updateMood(input: {
          dayId: $dayId,
          mood: $mood
        }) {
          clientMutationId
          errors
          day {
            id
            mood {
              id
              mood
            }
          }
        }
      }
    GRAPHQL
  end

  let(:data) { graph_response.dig('data', 'updateMood') }

  def post_update_mood(authenticated: true, day_id: day.id.to_s, mood: new_mood)
    context = authenticated ? { current_user: day.user } : {}
    post_graph(
      query,
      { dayId: day_id, mood: mood },
      context: context
    )
  end

  context 'when user is not authenticated' do
    it 'returns a not authenticated error' do
      post_update_mood(authenticated: false)

      expect(graph_response.dig('errors', 0, 'message')).to eq('Not authenticated')
    end
  end

  context 'when user is authenticated' do
    context 'when mood is updated' do
      it 'updates the mood value' do
        post_update_mood

        expect(day.reload.mood.mood).to eq(new_mood.to_sym)
        expect(data.dig('day', 'mood', 'mood')).to eq(new_mood)
        expect(data['errors']).to be_empty
      end
    end

    context 'when user does not own the day' do
      it 'does not update the mood' do
        another_day = create(:day, :with_mood)
        original_mood = day.mood.mood

        post_update_mood(day_id: another_day.id.to_s)

        expect(day.reload.mood.mood).to eq(original_mood)
        expect(data['day']).to be_nil
        expect(data['errors']).to include('Day not found')
      end
    end

    context 'when day does not exist' do
      it 'returns a day not found error' do
        post_update_mood(day_id: 'invalid_id')

        expect(data['day']).to be_nil
        expect(data['errors']).to include('Day not found')
      end
    end

    context 'when mood does not exist' do
      let!(:day) { create(:day) }

      it 'returns a mood not found error' do
        post_update_mood

        expect(data['day']).to be_nil
        expect(data['errors']).to include('Mood not found')
      end
    end
  end
end
