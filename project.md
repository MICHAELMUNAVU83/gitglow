# GitGlow 🌟

### _Turn your CV and GitHub into a profile that gets you hired._

---

## Overview

GitGlow is a single-page Phoenix LiveView web application that helps developers craft a stunning, personalised GitHub profile `README.md`. Users provide their CV (PDF), GitHub username, and optionally their personal website. GitGlow ingests all this data, runs it through OpenAI, asks smart clarifying questions, and generates a polished Markdown file the user can drop straight into their GitHub profile repo.

---

## User Journey

```
1. Landing Page
   └── Minimal hero → CTA: "Start the 3-step setup"

2. Input Stage
   ├── Step 1: Upload CV (PDF) + enter GitHub username or URL
   ├── Step 2: (Optional) enter personal website URL
   └── Step 3: Choose a README style with visible examples

3. Processing Stage
   ├── PDF parsed via Poppler → extracted text
   ├── GitHub API → repos, languages, stars, bio, pinned repos
   ├── Website scraped → visible text content
   └── All context sent to OpenAI for analysis

4. Questions Stage
   ├── AI generates 5–7 ambiguous, insight-driven questions
   ├── UI confirms the extracted CV text was included
   └── User answers in a clean step-by-step form

5. Generation Stage
   └── OpenAI synthesises everything → README.md output

6. Result Stage
   ├── Live Markdown preview (rendered)
   ├── Raw `.md` copy/download
   └── CTA: "Copy to clipboard" / "Download .md"
```

---

## Architecture

### Stack

| Layer            | Technology                                         |
| ---------------- | -------------------------------------------------- |
| Framework        | Phoenix LiveView (Elixir)                          |
| AI               | OpenAI API (`gpt-4o`)                              |
| PDF Parsing      | Poppler Utils (via `System.cmd/3`)                 |
| GitHub Data      | GitHub REST API (unauthenticated + optional token) |
| Web Scraping     | `HTTPoison` + `Floki` (HTML parser)                |
| Styling          | Tailwind CSS (minimal, custom design system)       |
| File Handling    | Phoenix `live_file_input` + `Plug.Upload`          |
| Markdown Preview | `earmark` (Elixir MD renderer) or JS (`marked.js`) |
| Deployment       | Fly.io (recommended)                               |

---

## Phoenix LiveView Architecture

### Single LiveView Page: `GitGlowLive`

The entire app lives in **one LiveView** (`lib/gitglow_web/live/gitglow_live.ex`) using a **step-based state machine**:

```
:landing → :input → :processing → :questions → :generating → :result
```

Each step renders a different component, giving the feel of a multi-step wizard without page reloads.

The input stage is split into smaller steps so the user only has to focus on one decision at a time.

### Key Assigns

```elixir
socket
|> assign(:step, :landing)
|> assign(:input_step, 1)
|> assign(:github, "")
|> assign(:website, "")
|> assign(:cv_text, nil)
|> assign(:github_data, %{})
|> assign(:website_text, nil)
|> assign(:style, :minimal)
|> assign(:questions, [])
|> assign(:answers, %{})
|> assign(:readme, nil)
|> allow_upload(:cv, accept: ~w(.pdf), max_entries: 1)
```

### Step Components

```
components/
├── landing_component.ex       # Hero + CTA
├── input_component.ex         # Guided 3-step input flow + style samples
├── processing_component.ex    # Animated progress indicator
├── questions_component.ex     # AI-generated Q&A form
├── generating_component.ex    # "Crafting your profile..." loader
└── result_component.ex        # Preview + download
```

---

## Data Ingestion Pipeline

### 1. PDF Parsing (Poppler)

```elixir
defmodule GitGlow.Parser.CV do
  def extract(pdf_path) do
    case System.cmd("pdftotext", [pdf_path, "-"], stderr_to_stdout: true) do
      {text, 0} -> {:ok, String.trim(text)}
      {error, _} -> {:error, error}
    end
  end
end
```

Poppler must be installed on the server (`apt install poppler-utils`).

### 2. GitHub API

```elixir
defmodule GitGlow.Parser.GitHub do
  @base "https://api.github.com"

  def fetch(username) do
    with {:ok, profile} <- get("/users/#{username}"),
         {:ok, repos}   <- get("/users/#{username}/repos?sort=stars&per_page=6") do
      {:ok, %{
        name: profile["name"],
        bio: profile["bio"],
        location: profile["location"],
        blog: profile["blog"],
        public_repos: profile["public_repos"],
        followers: profile["followers"],
        repos: Enum.map(repos, &summarise_repo/1)
      }}
    end
  end

  defp summarise_repo(r), do: %{
    name: r["name"],
    description: r["description"],
    language: r["language"],
    stars: r["stargazers_count"],
    url: r["html_url"]
  }
end
```

### 3. Website Scraping

```elixir
defmodule GitGlow.Parser.Website do
  def scrape(url) do
    with {:ok, %{body: html}} <- HTTPoison.get(url, [], follow_redirect: true),
         {:ok, doc}           <- Floki.parse_document(html) do
      text =
        doc
        |> Floki.find("p, h1, h2, h3, li, span")
        |> Floki.text()
        |> String.slice(0, 3000)   # cap context size

      {:ok, text}
    end
  end
end
```

---

## OpenAI Integration

### Step A — Generate Questions

```elixir
defmodule GitGlow.AI do
  @model "gpt-4o"

  def generate_questions(context) do
    prompt = """
    You are helping a developer craft their GitHub profile README.
    Based on the following context, generate exactly 6 insightful questions
    that will help personalise their profile. Questions should be open-ended,
    thought-provoking, and draw out information not obvious from their CV or GitHub.

    Context:
    #{context}

    Return a JSON array of question strings only.
    """
    call(prompt)
  end

  def generate_readme(context, style, answers) do
    prompt = """
    You are a professional developer brand writer. Using the context and answers
    below, generate a stunning GitHub profile README.md in the "#{style}" style.

    Context:
    #{context}

    User's answers to personalisation questions:
    #{format_answers(answers)}

    Rules:
    - Use Markdown only
    - Be concise and impactful
    - Match the #{style} style (see style guide in tools.md)
    - Include: intro, tech stack, top projects, a fun fact or quote
    - Do NOT use placeholder text
    """
    call(prompt)
  end

  defp call(prompt) do
    body = Jason.encode!(%{
      model: @model,
      messages: [%{role: "user", content: prompt}],
      temperature: 0.8
    })

    case HTTPoison.post(
      "https://api.openai.com/v1/chat/completions",
      body,
      [{"Authorization", "Bearer #{openai_key()}"}, {"Content-Type", "application/json"}]
    ) do
      {:ok, %{body: resp}} ->
        resp
        |> Jason.decode!()
        |> get_in(["choices", Access.at(0), "message", "content"])
        |> then(&{:ok, &1})
      {:error, e} -> {:error, e}
    end
  end
end
```

---

## README Styles

Users choose one of four styles before AI generates their profile:

| Style        | Vibe                                                          |
| ------------ | ------------------------------------------------------------- |
| **Minimal**  | Clean white space, short punchy lines, essentials only        |
| **Hacker**   | Terminal aesthetic, ASCII art header, raw and technical       |
| **Story**    | Narrative-driven, warm tone, reads like a personal blog intro |
| **Showcase** | Heavy on projects, badges, stats, GitHub streak widgets       |

---

## UI Design Principles

- **One page, one scroll** — no routing, no tabs
- **Generous white space** — content breathes
- **Monospace accents** — for code snippets and step labels
- **Subtle animations** — progress steps, loader pulses
- **Two-tone palette** — near-white background, deep ink text, single accent colour (e.g. indigo or emerald)
- **Mobile-first** — stacked layout on small screens

---

## Project Structure

```
gitglow/
├── lib/
│   ├── gitglow/
│   │   ├── ai.ex                   # OpenAI integration
│   │   ├── parser/
│   │   │   ├── cv.ex               # Poppler PDF parser
│   │   │   ├── github.ex           # GitHub API client
│   │   │   └── website.ex          # Web scraper
│   │   └── readme_builder.ex       # Orchestrates pipeline
│   └── gitglow_web/
│       ├── live/
│       │   └── gitglow_live.ex     # Main LiveView
│       └── components/
│           ├── landing_component.ex
│           ├── input_component.ex
│           ├── processing_component.ex
│           ├── questions_component.ex
│           ├── generating_component.ex
│           └── result_component.ex
├── assets/
│   ├── css/app.css                 # Tailwind + custom tokens
│   └── js/app.js                  # marked.js for MD preview
├── config/
│   ├── config.exs
│   └── runtime.exs                # OPENAI_API_KEY, GITHUB_TOKEN
└── mix.exs
```

---

## Environment Variables

```bash
OPENAI_API_KEY=sk-...
GITHUB_TOKEN=ghp_...          # Optional — raises rate limit from 60 to 5000 req/hr
SECRET_KEY_BASE=...
PHX_HOST=gitglow.fly.dev
```

---

## Milestones

| #   | Milestone          | Description                                                    |
| --- | ------------------ | -------------------------------------------------------------- |
| 1   | **Scaffold**       | `mix phx.new gitglow --no-ecto`, Tailwind setup, base LiveView |
| 2   | **Input Stage**    | File upload, GitHub/URL fields, style picker                   |
| 3   | **Parsers**        | CV (Poppler), GitHub API, website scraper                      |
| 4   | **AI — Questions** | OpenAI call → dynamic Q&A step                                 |
| 5   | **AI — README**    | Final generation with style + answers                          |
| 6   | **Result Stage**   | Rendered preview + download                                    |
| 7   | **Polish**         | Animations, mobile, error states, rate limiting                |
| 8   | **Deploy**         | Fly.io, env config, Poppler on Docker image                    |
