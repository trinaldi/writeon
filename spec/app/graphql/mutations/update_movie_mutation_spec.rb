require 'rails_helper'

RSpec.describe Mutations::UpdateMovie, type: :request do
  include_context 'with GraphQL Client'

  let!(:day) { create(:day) }
  let!(:movie) do
    day.movies.create!(
      title: 'Original Title',
      year: 2020,
      rating: 3,
      plot: 'Original plot',
      review: 'Original review',
      watched_at: day.date.to_datetime
    )
  end

  let(:query) do
    <<~GRAPHQL
      mutation(
        $dayId: ID!
        $movieId: ID!
        $title: String
        $year: Int
        $rating: Int
        $plot: String
        $review: String
        $watchedAt: ISO8601DateTime
      ) {
        updateMovie(input: {
          dayId: $dayId
          movieId: $movieId
          title: $title
          year: $year
          rating: $rating
          plot: $plot
          review: $review
          watchedAt: $watchedAt
        }) {
          errors
          day {
            id
            movies {
              id
              title
              year
              rating
              plot
              review
              watchedAt
            }
          }
        }
      }
    GRAPHQL
  end

  def post_update_movie(authenticated: true, day_id: day.id.to_s,
                        movie_id: movie.id.to_s, **attributes)
    context = authenticated ? { current_user: day.user } : {}

    post_graph(
      query,
      {
        dayId: day_id,
        movieId: movie_id,
        **attributes
      },
      context: context
    )
  end

  describe 'when user is not authenticated' do
    it 'returns a not authenticated error' do
      post_update_movie(authenticated: false, title: 'Updated Title')

      expect(graph_response.dig('errors', 0, 'message'))
        .to eq('Not authenticated')
    end
  end

  describe 'when user is authenticated' do
    it 'updates the movie' do
      post_update_movie(
        title: 'Updated Title',
        year: 2024,
        rating: 5,
        review: 'Updated review'
      )

      expect(graph_response.dig('data', 'updateMovie', 'errors')).to be_empty

      updated_movie = graph_response.dig(
        'data', 'updateMovie', 'day', 'movies', 0
      )

      expect(updated_movie).to include(
        'title' => 'Updated Title',
        'year' => 2024,
        'rating' => 5,
        'review' => 'Updated review'
      )
    end

    it 'updates only the provided attributes' do
      post_update_movie(title: 'Updated Title')

      expect(movie.reload.title).to eq('Updated Title')
      expect(movie.year).to eq(2020)
      expect(movie.rating).to eq(3)
      expect(movie.review).to eq('Original review')
    end

    it 'returns an error when no attributes are provided' do
      post_update_movie

      expect(graph_response.dig('data', 'updateMovie', 'errors'))
        .to eq(['No attributes provided'])
    end

    it 'returns validation errors when the rating is invalid' do
      post_update_movie(rating: 6)

      expect(graph_response.dig('data', 'updateMovie', 'day')).to be_nil
      expect(graph_response.dig('data', 'updateMovie', 'errors')).to be_present
    end

    it 'does not update a movie belonging to another user' do
      other_day = create(:day)

      post_update_movie(
        day_id: other_day.id.to_s,
        title: 'Unauthorized update'
      )

      expect(graph_response.dig('data', 'updateMovie', 'day')).to be_nil
      expect(graph_response.dig('data', 'updateMovie', 'errors'))
        .to eq(['Record not found'])

      expect(movie.reload.title).to eq('Original Title')
    end

    it 'returns an error when the day does not exist' do
      post_update_movie(day_id: BSON::ObjectId.new.to_s, title: 'Updated')

      expect(graph_response.dig('data', 'updateMovie', 'errors'))
        .to eq(['Record not found'])
    end

    it 'returns an error when the movie does not exist' do
      post_update_movie(movie_id: BSON::ObjectId.new.to_s, title: 'Updated')

      expect(graph_response.dig('data', 'updateMovie', 'errors'))
        .to eq(['Record not found'])
    end
  end
end
