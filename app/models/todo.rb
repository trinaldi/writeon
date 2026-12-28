class Todo
  include Mongoid::Document
  include Mongoid::Timestamps

  field :done, type: Boolean, default: false
  field :task, type: String

  validates :done, inclusion: { in: [true, false] }
  validates :task, presence: true

  embedded_in :day
end
