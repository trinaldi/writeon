FactoryBot.define do
  factory :day do
    user

    sequence(:date) { |n| Time.zone.today - n.days }

    trait :with_todos do
      after(:create) do |day|
        create_list(:todo, 2, day: day)
      end
    end

    trait :with_journal do
      after(:create) do |day|
        day.update!(journal: FactoryBot.build(:journal))
        day.journal.notes.create!(FactoryBot.attributes_for(:note))
      end
    end

    trait :with_movies do
      after(:create) do |day|
        day.movies.create!(FactoryBot.attributes_for(:movie))
      end
    end

    trait :with_mood do
      after(:build) do |day|
        day.build_mood(mood: build(:mood).mood)
      end
    end

    trait :full do
      with_todos
      with_journal
      with_movies
      with_mood
    end
  end
end
