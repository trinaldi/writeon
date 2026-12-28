require 'rails_helper'

RSpec.describe Mutations::DeleteMovie, type: :request do
  include_context 'with GraphQL Client'

  let!(:day) { create(:day) }
  let!(:movie) do
    day.movies.create!(
      title: 'Movie to delete',
      year: 2020,
      rating: 3,
      watched_at: day.date.to_datetime
    )
  end

  let(:query) do
    <<~GRAPHQL
      mutation($dayId: ID!, $movieId: ID!) {
        deleteMovie(input: {
          dayId: $dayId
          movieId: $movieId
        }) {
          errors
          day {
            id
            movies {
              id
              title
            }
          }
        }
      }
    GRAPHQL
  end

  def post_delete_movie(authenticated: true, day_id: day.id.to_s,
                        movie_id: movie.id.to_s)
    context = authenticated ? { current_user: day.user } : {}

    post_graph(
      query,
      { dayId: day_id, movieId: movie_id },
      context: context
    )
  end

  describe 'when user is not authenticated' do
    it 'returns a not authenticated error' do
      post_delete_movie(authenticated: false)

      expect(graph_response.dig('errors', 0, 'message'))
        .to eq('Not authenticated')
    end
  end

  describe 'when user is authenticated' do
    it 'deletes the movie' do
      expect do
        post_delete_movie
      end.to change { day.reload.movies.count }.by(-1)

      expect(graph_response.dig('data', 'deleteMovie', 'errors')).to be_empty
    end

    it 'does not delete a movie belonging to another user' do
      other_day = create(:day)

      post_delete_movie(day_id: other_day.id.to_s)

      expect(graph_response.dig('data', 'deleteMovie', 'day')).to be_nil
      expect(graph_response.dig('data', 'deleteMovie', 'errors'))
        .to eq(['Record not found'])

      expect(movie.reload).to be_present
    end

    it 'returns an error when the day does not exist' do
      post_delete_movie(day_id: BSON::ObjectId.new.to_s)

      expect(graph_response.dig('data', 'deleteMovie', 'errors'))
        .to eq(['Record not found'])
    end

    it 'returns an error when the movie does not exist' do
      post_delete_movie(movie_id: BSON::ObjectId.new.to_s)

      expect(graph_response.dig('data', 'deleteMovie', 'errors'))
        .to eq(['Record not found'])
    end
  end
end
