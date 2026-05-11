FROM ruby:3.4-slim

WORKDIR /app
COPY . .

CMD ["ruby", "-Ilib:test", "-e", "Dir[\"test/test_*.rb\"].sort.each { |f| require_relative f }"]
