module Mutations
  class DeleteTodo < Mutations::BaseMutation
    argument :day_id, ID, required: true
    argument :todo_id, ID, required: true

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(day_id:, todo_id:)
      authenticate_user!

      day = current_user.days.find(day_id)
      todo = day.todos.find(todo_id)

      todo.destroy

      { day: day, errors: [] }
    rescue Mongoid::Errors::DocumentNotFound
      { day: nil, errors: ['Record not found'] }
    end
  end
end
