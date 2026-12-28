require 'rails_helper'

describe 'Update Todo mutation', type: :request do
  include_context 'with GraphQL Client'

  let!(:day) { create(:day, todos: [{ task: 'update me', done: false }]) }

  let(:query) do
    <<-GRAPHQL
    mutation UpdateTodo($dayId: ID!, $todoId: ID!, $task: String, $done: Boolean) {
      updateTodo(input: { dayId: $dayId, todoId: $todoId, task: $task, done: $done }) {
        errors
        day {
          id
          todos {
            id
            done
            task
          }
        }
      }
    }
    GRAPHQL
  end

  let(:data) { graph_response['data']['updateTodo'] }

  def post_update(authenticated: true, **attributes)
    variables = {
      dayId: day.id.to_s,
      todoId: day.todos.first.id.to_s
    }.merge(attributes)

    context = authenticated ? { current_user: day.user } : {}

    post_graph(query, variables, context: context)
  end

  context 'when user is not authenticated' do
    it 'returns a not authenticated error' do
      post_update(done: true, authenticated: false)

      expect(graph_response['errors'].first['message']).to eq('Not authenticated')
    end
  end

  context 'when updating done' do
    it 'updates the todo status' do
      post_update(done: true)

      expect(day.reload.todos.first.done).to be(true)
      expect(data['errors']).to be_empty
    end

    it 'accepts false as a value' do
      day.todos.first.update!(done: true)

      post_update(done: false)

      expect(day.reload.todos.first.done).to be(false)
      expect(data['errors']).to be_empty
    end
  end

  context 'when updating task' do
    it 'updates the todo description' do
      post_update(task: 'new description')

      expect(day.reload.todos.first.task).to eq('new description')
      expect(data['errors']).to be_empty
    end
  end

  context 'when updating both attributes' do
    it 'updates the todo description and status' do
      post_update(task: 'new description', done: true)

      expect(day.reload.todos.first.task).to eq('new description')
      expect(day.todos.first.done).to be(true)
      expect(data['errors']).to be_empty
    end
  end

  context 'when no attributes are provided' do
    it 'returns an error' do
      post_update

      expect(data['errors']).to include('No attributes provided')
      expect(data['day']).to be_nil
    end
  end

  context 'when day does not exist' do
    it 'returns an error' do
      post_update(dayId: 'invalid_id', done: true)

      expect(data['errors']).to include('Record not found')
      expect(data['day']).to be_nil
    end
  end

  context 'when todo does not exist' do
    it 'returns an error' do
      post_update(todoId: 'invalid_id', done: true)

      expect(data['errors']).to include('Record not found')
      expect(data['day']).to be_nil
    end
  end
end
