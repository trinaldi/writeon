module Mutations
  class UpdateTodo < Mutations::BaseMutation
    argument :day_id, ID, required: true
    argument :done, Boolean, required: false
    argument :task, String, required: false
    argument :todo_id, ID, required: true

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(day_id:, todo_id:, task: nil, done: nil)
      authenticate_user!

      return failure('No attributes provided') if task.nil? && done.nil?

      day = current_user.days.find(day_id)
      todo = day.todos.find(todo_id)

      update_todo(day, todo, task, done)
    rescue Mongoid::Errors::DocumentNotFound
      failure('Record not found')
    end

    private

    def update_todo(day, todo, task, done)
      success = todo.update(todo_attributes(task, done))

      {
        day: success ? day : nil,
        errors: success ? [] : todo.errors.full_messages
      }
    end

    def todo_attributes(task, done)
      {}.tap do |attributes|
        attributes[:task] = task unless task.nil?
        attributes[:done] = done unless done.nil?
      end
    end

    def failure(message)
      { day: nil, errors: [message] }
    end
  end
end
