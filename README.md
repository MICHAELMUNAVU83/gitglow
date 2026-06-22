# GitGlow 🌟

_Turn your CV and GitHub into a profile that gets you hired._

GitGlow is a single-page Phoenix LiveView app that reads your CV (PDF), your
GitHub profile, and (optionally) your personal website, asks a handful of sharp
clarifying questions, and generates a polished GitHub profile `README.md` you can
drop straight into your profile repo.

## How it works

A single LiveView (`GitglowWeb.GitGlowLive`) drives a step-based state machine:

```
:landing → :input → :processing → :questions → :generating → :result
```

| Stage        | What happens                                                            |
| ------------ | ---------------------------------------------------------------------- |
| Input        | Upload CV, enter GitHub username/URL + optional website, pick a style  |
| Processing   | CV parsed (Poppler), GitHub API queried, website scraped — concurrently |
| Questions    | OpenAI generates 6 personalisation questions                           |
| Generating   | OpenAI synthesises the final README from context + answers             |
| Result       | Rendered Markdown preview, raw view, copy & download `.md`             |

### Architecture

- **Parsers** (`lib/gitglow/parser/`) — `CV` (Poppler `pdftotext`), `GitHub`
  (REST API via `Req`), `Website` (`Req` + `Floki`).
- **`Gitglow.ReadmeBuilder`** — gathers context concurrently and assembles the
  prompt context.
- **`Gitglow.AI`** — OpenAI Chat Completions wrapper (questions + README).
- **Components** (`lib/gitglow_web/components/`) — one function component per step.
- Markdown is rendered server-side with `Earmark`; copy/download are handled by
  the `ReadmeActions` JS hook.

## Running locally

Prerequisites: Elixir/Erlang and **Poppler** (`brew install poppler` on macOS,
`apt install poppler-utils` on Debian/Ubuntu).

```bash
export OPENAI_API_KEY=sk-...      # required
export GITHUB_TOKEN=ghp_...       # optional — raises GitHub rate limit 60 → 5000/hr

mix setup
mix phx.server
```

Visit [`localhost:4000`](http://localhost:4000).

## Tests

```bash
mix test
```

## Deploying

A `Dockerfile` (generated via `mix phx.gen.release --docker`, with
`poppler-utils` added) is included. Set `OPENAI_API_KEY`, `SECRET_KEY_BASE`,
`PHX_HOST`, and optionally `GITHUB_TOKEN` in the runtime environment. The app is
stateless — no database required.
