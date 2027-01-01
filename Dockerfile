FROM ruby:4.1.0-slim-bookworm

RUN apt-get update && apt-get install -y --no-install-recommends \
  build-essential \
  git \
  tzdata \
  libyaml-dev \
  libffi-dev \
  pkg-config \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY Gemfile Gemfile.lock ./

RUN gem install bundler -v 4.1.4

RUN bundle install

COPY . .

RUN mkdir -p tmp/pids tmp/cache tmp/sockets log

EXPOSE 3000

CMD ["bundle", "exec", "rails", "server", "-b", "0.0.0.0", "-p", "3000"]
