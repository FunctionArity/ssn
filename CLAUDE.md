# CLAUDE.md — Servicio Sacerdotal Nocturno (SSN)

## Project Overview

**SSN** is a Rails 8.1 application for managing nighttime priest duty schedules, services, and coordination in Argentina. It's part of the Catholic Church's emergency priest services (Servicio Sacerdotal de Urgencia y Nocturno).

The application organizes:
- **Guards** (Guardias) — Nightly assignments with priests, vocalists, and guardians
- **Priests** — Availability and schedule coordination
- **Services** — Records of services rendered (patient, facility, sacraments)
- **Public site** — Directory of service locations and contact information

## Tech Stack

- **Ruby:** 4.0.1
- **Rails:** 8.1.4+ (Rails 8 with modern defaults)
- **Database:** PostgreSQL
- **Frontend:** Hotwire (Turbo + Stimulus), Tailwind CSS, esbuild
- **Authentication:** Devise with Google OAuth, JWT tokens for API
- **Testing:** Minitest with parallel execution (99.3% line coverage target)
- **CI/CD:** GitHub Actions (code review, tests, deployments)

## Project Structure

### Key Directories

```
app/
├── models/              # 50+ models including Guard, Service, Headquarter, etc.
├── controllers/
│   ├── api/v1/         # RESTful API endpoints (OpenAPI schema-based)
│   ├── guards_controller.rb
│   └── services_controller.rb
├── views/              # ERB templates with Tailwind, Turbo frames
├── javascript/         # Stimulus controllers
└── assets/            # Images, stylesheets, fonts

test/
├── controllers/
├── models/
├── system/            # End-to-end browser tests
└── test_helper.rb

config/
├── routes.rb          # RESTful routing with namespaces
├── openapi.yaml       # API schema (OpenAPI 3.0)
└── deploy.yml         # Deployment configuration
```

### Core Models

- **Guard** — A nightly shift with assigned priest, vocal, and guardians
- **Service** — Records of sacraments provided during a guard
- **Headquarter** — Diocese/location information
- **User** — Priests, vocalists, guardians, admins
- **HealthFacility** — Hospitals and health centers where services occur
- **PushSubscription** — PWA notifications for on-call staff

## Development Workflow

### Setup

```bash
bundle install
rails db:create db:migrate db:seed
bin/dev  # Runs Rails, esbuild, and Tailwind CSS in one process
```

### Running Tests

```bash
bundle exec rails test                # All tests (903 tests target)
bundle exec rails test:system         # Browser-based integration tests
bundle exec rails test test/models/  # Specific test directory
```

**Test standards:**
- 99.3% line coverage minimum
- Tests run in parallel (16 processes)
- Skip expected failures marked explicitly (e.g., OpenAPI schema issues)
- System tests use Selenium WebDriver 4.55+

### Code Quality

- **Type checking:** Rails app with strict null checking
- **Linting:** Code should follow Rails conventions; no explicit linter enforced but style matters
- **API:** OpenAPI 3.0 schema in `config/openapi.yaml` — keep it in sync with controllers
- **Security:** JWT denylist for logout, secure password handling (bcrypt), HMAC key validation

## Code Style & Patterns

### UI Components

- **Reuse existing component styles** rather than inventing new ones
- Match the form card patterns used in index views throughout the application
- Use Tailwind utilities; avoid custom CSS unless necessary
- Stimulus controllers for interactivity; Turbo for navigation

### Controllers & APIs

- RESTful routes; use Rails conventions
- API endpoints follow OpenAPI schema (must keep spec updated)
- Controllers use `before_action` for auth/authorization (Devise + Pundit-like patterns)
- Proper HTTP status codes (200, 201, 204, 400, 401, 403, 404, 422, 500)

### Models

- Use Rails associations (`has_many`, `belongs_to`, `through`)
- Validations in model; keep business logic clear
- Soft deletes where appropriate (guards, services often archived)
- Scopes for common queries (`active`, `by_date`, etc.)

### Database

- PostgreSQL-specific features (arrays, JSON, full-text search) are acceptable
- Migrations must be reversible; use `reversible { }` blocks
- Use `change` for simple migrations; `up`/`down` for complex ones
- Foreign keys and indexes required for all relationships

## Git Workflow

### Branching

- **Main branch:** `main` — always deployable, all tests passing
- **Feature branches:** `feature/description` or `fix/description`
- **Dependabot:** Automatically creates PR branches; consolidate with `/bump-dependencies` skill

### Commits

- **Write clear, descriptive messages** following conventional commits where possible
- **Never commit unprompted.** Code is reviewed before committing.
- Fix commits over amending (new commits preserve history)
- Attribute commits: `Co-Authored-By: Claude <noreply@anthropic.com>` when appropriate

### Pull Requests

- Squash + merge for single logical changes
- Include a summary of what changed and why
- Reference related issues with `Closes #123` or `Relates to #456`
- Ensure all 903 tests pass and coverage stays ≥99.3%

## Security Considerations

- **Authentication:** Devise + Google OAuth; JWT tokens for API with denylist on logout
- **Authorization:** Role-based access (admin, priest, volunteer, public)
- **HMAC keys:** Minimum length enforced (see `fix: enforce minimum HMAC key length` commit)
- **Service vulnerability:** No dangerous `send` calls in user-facing code (see commit history)
- **CSRF:** Token required for all state-changing requests
- **SQL injection:** Use parameterized queries; Rails ORM protects by default

## Deployment & CI/CD

### GitHub Actions

Workflows in `.github/workflows/`:
- `claude.yml` — Tests, linting, coverage on every push
- `claude-code-review.yml` — Code review checks (OpenAPI schema, style)
- `dependabot.yml` — Automatic dependency updates

### Environment Variables

Production and staging use encrypted GitHub secrets:
- `RAILS_MASTER_KEY` — Rails credentials encryption key
- `DEVISE_JWT_SECRET_KEY` — JWT signing key
- `DATABASE_URL` — PostgreSQL connection string
- Google OAuth credentials if deploying

## Common Tasks

### Adding a New Model

1. Generate: `rails g model Guard user:references schedule:datetime`
2. Add associations, validations in the model
3. Create tests: `test/models/guard_test.rb`
4. Run: `bundle exec rails test test/models/guard_test.rb`
5. Keep test coverage ≥99.3%

### Adding an API Endpoint

1. Add route in `config/routes.rb` (e.g., `resources :guards`)
2. Create controller action in `app/controllers/api/v1/guards_controller.rb`
3. Add endpoint to `config/openapi.yaml`
4. Create system test or controller test
5. Verify: `bundle exec rails test`

### Database Migrations

1. Generate: `rails g migration AddNameToGuard name:string`
2. Write reversible migration
3. Test locally: `rails db:migrate db:rollback`
4. Run full test suite to ensure consistency

### Updating Dependencies

Use `/bump-dependencies` skill to consolidate open dependabot PRs:
- Automatically merges all open `Bump` PRs into one branch
- Regenerates `Gemfile.lock` with consistent dependencies
- Runs full test suite
- Opens single consolidated PR

## Useful Commands

```bash
# Server
bin/dev

# Tests
bundle exec rails test                       # All tests
bundle exec rails test test/models/guard_test.rb  # Specific test
bundle exec rails test:system                # System/browser tests

# Database
rails db:migrate
rails db:rollback
rails db:seed
rails db:reset

# Code
rails routes                     # List all routes
rails console                    # Interactive Ruby shell
bundle update                    # Update gems to latest versions
bundle audit                     # Security vulnerability check

# Credentials
EDITOR=nano rails credentials:edit  # Edit encrypted secrets

# API
bin/rails openapi:generate      # Regenerate OpenAPI schema (if applicable)
```

## Code Review Expectations

- **Coverage:** Every change should maintain ≥99.3% line coverage
- **Tests pass:** All 903 tests must pass; skips are OK if pre-existing
- **Style:** Follow Rails conventions; reuse existing patterns
- **Security:** No new vulnerabilities; validate at system boundaries only
- **Comments:** Only when WHY is non-obvious (constraints, workarounds, surprising behavior)
- **Git history:** Clean, logical commits; descriptive messages

## Resources

- Rails 8.1 Guides: https://guides.rubyonrails.org
- Hotwire Handbook: https://hotwired.dev
- PostgreSQL Docs: https://www.postgresql.org/docs/
- OpenAPI 3.0 Spec: https://spec.openapis.org/oas/v3.0.3
- Repository: https://github.com/FunctionArity/ssn

## Questions?

If something is unclear or you need clarification on conventions, project goals, or specific features, ask. This file is a guide, not gospel—clarity and correctness come first.
