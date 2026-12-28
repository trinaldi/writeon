require 'rails_helper'

describe 'Delete Todo mutation', type: :request do
  include_context 'with GraphQL Client'

  let!(:day) { create(:day, todos: [{ task: 'delete me', done: false }]) }

  let(:query) do
    <<-GRAPHQL
    mutation DeleteTodo($dayId: ID!, $todoId: ID!) {
      deleteTodo(input: { dayId: $dayId, todoId: $todoId }) {
        errors
        day {
          id
          todos {
            id
            task
            done
          }
        }
      }
    }
    GRAPHQL
  end

  let(:data) { graph_response['data']['deleteTodo'] }

  def post_delete(authenticated: true, **attributes)
    variables = {
      dayId: day.id.to_s,
      todoId: day.todos.first.id.to_s
    }.merge(attributes)

    context = authenticated ? { current_user: day.user } : {}

    post_graph(query, variables, context: context)
  end

  context 'when user is not authenticated' do
    it 'returns a not authenticated error' do
      post_delete(authenticated: false)

      expect(graph_response['errors'].first['message']).to eq('Not authenticated')
    end
  end

  context 'when todo exists' do
    it 'deletes the todo' do
      post_delete

      expect(day.reload.todos).to be_empty
      expect(data['errors']).to be_empty
      expect(data['day']['todos']).to be_empty
    end
  end

  context 'when day does not exist' do
    it 'returns an error' do
      post_delete(dayId: 'invalid_id')

      expect(data['errors']).to include('Record not found')
      expect(data['day']).to be_nil
    end
  end

  context 'when todo does not exist' do
    it 'returns an error' do
      post_delete(todoId: 'invalid_id')

      expect(data['errors']).to include('Record not found')
      expect(data['day']).to be_nil
    end
  end
end
