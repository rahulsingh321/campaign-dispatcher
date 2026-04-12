# Campaign Dispatcher

## Setup

Install dependencies and prepare the database:

```bash
cp config/database.yml.example config/database.yml
bundle install
bin/setup
```

## Running Tests

Run the RSpec suite:

```bash
bundle exec rspec
```

Run the existing Rails test suites during the transition:

```bash
bin/rails test
bin/rails test:system
```
