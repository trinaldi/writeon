require 'rails_helper'

describe 'Days Query', type: :request do
  include_context 'with GraphQL Client'

  let!(:days) { create_list(:day, 10, user: create(:user)) }
  let(:user) { days.first.user }

  let(:query) do
    <<-GRAPHQL
    {
      days(first: 20) {
        nodes {
          id
          date
          todos {
            id
            done
            task
          }
          journal {
            content
            notes {
              id
              content
              happenedAt
            }
          }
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
        pageInfo {
          hasNextPage
          endCursor
        }
      }
    }
    GRAPHQL
  end

  context 'when user is not authenticated' do
    before { post_graph(query) }

    it 'returns a not authenticated error' do
      expect(graph_response['errors'].first['message']).to eq('Not authenticated')
    end
  end

  context 'when calling days query' do
    before { post_graph(query, context: { current_user: user }) }

    it 'returns the days with associations' do
      expected_days = days.map do |day|
        {
          'id' => day.id.to_s,
          'date' => day.date.to_s,
          'todos' => day.todos.map do |t|
            { 'id' => t.id.to_s, 'done' => t.done, 'task' => t.task }
          end,
          'journal' => day.journal&.then do |journal|
            {
              'content' => journal.content,
              'notes' => journal.notes.map do |n|
                { 'id' => n.id.to_s, 'content' => n.content, 'happenedAt' => n.happened_at.iso8601 }
              end
            }
          end,
          'movies' => day.movies.map do |m|
            {
              'id' => m.id.to_s,
              'title' => m.title,
              'year' => m.year,
              'rating' => m.rating,
              'plot' => m.plot,
              'review' => m.review,
              'watchedAt' => m.watched_at.iso8601
            }
          end
        }
      end

      expect(graph_response.dig(:data, 'days', 'nodes')).to match_array(expected_days)
    end
  end

  context 'when paginating days' do
    let(:paginated_query) do
      <<-GRAPHQL
      {
        days(first: 5) {
          nodes {
            id
            date
          }
          pageInfo {
            hasNextPage
            endCursor
          }
        }
      }
      GRAPHQL
    end

    before { post_graph(paginated_query, context: { current_user: user }) }

    it 'returns only the requested number of days' do
      expect(graph_response.dig(:data, 'days', 'nodes').size).to eq(5)
    end

    it 'indicates that there are more days to fetch' do
      expect(graph_response.dig(:data, 'days', 'pageInfo', 'hasNextPage')).to be(true)
    end

    it 'returns days ordered by date descending' do
      dates = graph_response.dig(:data, 'days', 'nodes').pluck('date')
      expected_dates = days.sort_by(&:date).reverse.first(5).map { |d| d.date.to_s }

      expect(dates).to eq(expected_dates)
    end

    it 'allows fetching the next pages using the cursor' do
      first_cursor = graph_response.dig(:data, 'days', 'pageInfo', 'endCursor')

      expect(graph_response.dig(:data, 'days', 'nodes').size).to eq(5)
      expect(graph_response.dig(:data, 'days', 'pageInfo', 'hasNextPage')).to be(true)

      next_query = <<-GRAPHQL
      {
        days(first: 5, after: "#{first_cursor}") {
          nodes {
            id
            date
          }
          pageInfo {
            hasNextPage
            endCursor
          }
        }
      }
      GRAPHQL

      post_graph(next_query, context: { current_user: user })

      second_cursor = graph_response.dig(:data, 'days', 'pageInfo', 'endCursor')

      expect(graph_response.dig(:data, 'days', 'nodes').size).to eq(5)
      expect(graph_response.dig(:data, 'days', 'pageInfo', 'hasNextPage')).to be(false)
    end
  end

  context 'when another user has days' do
    let!(:other_day) { create(:day) }

    before { post_graph(query, context: { current_user: user }) }

    it 'does not return days belonging to another user' do
      ids = graph_response.dig(:data, 'days', 'nodes').pluck('id')

      expect(ids).not_to include(other_day.id.to_s)
    end
  end
end
