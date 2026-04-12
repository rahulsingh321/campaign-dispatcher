# Campaign Dispatcher

Campaign Dispatcher is a Rails 7 proof of concept for sending review-request campaigns to a list of customers and tracking delivery progress in real time. It uses Sidekiq for background work, Turbo Streams for live UI updates, PostgreSQL for persistence, Redis for both Sidekiq and Action Cable in development, Tailwind CSS for the interface, and RSpec for coverage.

## Stack

- Ruby `4.0.2`
- Rails `7.2.3.1`
- PostgreSQL
- Redis
- Hotwire: Turbo Frames and Turbo Streams
- Sidekiq
- Tailwind CSS
- RSpec, Capybara, and FactoryBot

## Domain Model

- `Campaign` stores the campaign title and lifecycle status: `pending`, `processing`, `completed`.
- `Contact` stores reusable customer identity by normalized email.
- `CampaignRecipient` is the join model between campaigns and contacts, and owns the campaign-specific delivery status: `queued`, `sent`, `failed`.

This keeps the schema normalized: the same contact can appear in multiple campaigns, while delivery state remains scoped to a single campaign run.

## Local Setup

1. Make sure PostgreSQL and Redis are running locally.
2. Run `bin/setup`.
3. If your local PostgreSQL credentials differ from the defaults, edit `config/database.yml`.
4. Start the app with `bin/dev`.
5. Open `http://localhost:3000`.

`bin/setup` copies `config/database.yml.example` to `config/database.yml` when needed and runs `bin/rails db:prepare`.

The sample database config uses these defaults:

- `POSTGRES_HOST=localhost`
- `POSTGRES_PORT=5432`
- `POSTGRES_USER=postgres`
- `POSTGRES_PASSWORD=postgres`

Action Cable uses Redis in development, so live Turbo updates require the Redis-backed cable adapter and the Sidekiq worker running at the same time. `bin/dev` starts:

- `web`: Rails server
- `css`: Tailwind watcher
- `worker`: Sidekiq

## Demo Flow

1. Create a campaign from the dashboard.
2. Paste one recipient per line using `Name,email@example.com`.
3. Submit the form and land on the campaign detail page.
4. Click `Send campaign`.
5. Watch recipient rows and campaign progress update live without a page refresh.

Example input:

```text
Jane Doe,jane@example.com
John Smith,john@example.com
Mina Patel,mina@example.com
```

## Running Tests

Run the full RSpec suite:

```bash
bundle exec rspec
```

Run the live UI system spec only:

```bash
bundle exec rspec spec/system/campaign_dispatch_spec.rb
```

System specs use headless Chrome through Selenium, so Chrome or Chromium needs to be available locally.

## Architecture Notes

- Campaign creation goes through `Campaigns::Create`, which parses the textarea input, validates each line, reuses existing contacts by normalized email, and creates the campaign transactionally.
- Dispatch starts through `Campaigns::StartDispatch`, which prevents duplicate starts by transitioning the campaign to `processing` before enqueueing `DispatchCampaignJob`.
- `DispatchCampaignJob` delegates to `Campaigns::Dispatch`, which processes only queued `CampaignRecipient` records in order and finalizes the campaign when no queued recipients remain.
- Delivery simulation is isolated in `Campaigns::DeliverySimulation`, which sleeps for a random `1..3` second delay to mimic provider latency.
- Turbo does the realtime work: the show page subscribes with `turbo_stream_from @campaign`, the progress card is replaced through a Turbo Frame target, and recipient rows are replaced individually through Turbo Stream broadcasts.
- Failure handling is recipient-scoped. If one recipient raises during dispatch, that row is marked `failed`, the error is logged, and the rest of the campaign continues.
- Retry behavior is intentionally conservative. Already processed recipients are skipped because dispatch only selects queued rows.

## Testing Strategy

- Request specs cover successful campaign creation and invalid textarea input.
- Job specs cover the happy path, forced recipient failure, and retry-safe reruns.
- The system spec covers create -> show -> send campaign -> live updates.
- The system spec stubs delivery latency and uses inline job execution inside the example so Turbo assertions stay deterministic.

## Trade-offs

- Textarea input was chosen over nested forms because the product flow is bulk entry, the parsing rules are simple, and contacts are reusable records rather than one-off nested children.
- Dispatch runs in one sequential job instead of fan-out child jobs. That keeps the code small, the progress semantics easy to reason about, and the realtime demo straightforward within the time limit.
- Turbo Streams and Frames do the UI synchronization directly. No Stimulus controller was added because the live behavior did not require client-side state management.
- The normal demo path is successful, but failure behavior is still implemented and tested deterministically by stubbing the delivery simulation in specs.
- Campaigns do not have a separate `failed` status. The proof of concept treats recipient-level failure counts as the operational signal while the campaign itself completes when processing finishes.

## Possible Next Steps

- CSV upload with preview and line-by-line correction.
- Per-recipient fan-out jobs for higher throughput.
- Campaign-level analytics and retry actions for failed recipients.
- Authentication and multi-tenant ownership.
