defmodule Gitglow.AI do
  @moduledoc """
  Thin wrapper around the OpenAI Chat Completions API for the two AI steps:

    * `generate_questions/1` — produce personalisation questions from context
    * `generate_readme/3`    — synthesise the final README from context + answers
  """

  require Logger

  @endpoint "https://api.openai.com/v1/chat/completions"
  @style_guide %{
    "minimal" =>
      "Clean and uncluttered, but still visual. Centered header block with name + tagline, a tasteful row of social/contact badges, generous white space, and a short tech-stack badge row. Skip heavy stat widgets and big tables — keep it elegant and breathable.",
    "hacker" =>
      "Terminal aesthetic. Open with an ASCII-art header in a fenced code block, then a `$ whoami` style intro. Use shields.io badges with the `flat-square` style, the github-readme-stats card, and a fenced code block listing the tech stack. Raw, technical, command-line flavoured — but still rich and visual.",
    "story" =>
      "Narrative-driven and warm — reads like a personal blog intro with a clear arc and personality. Still include a centered header, a row of social badges, and a tech-stack badge row, but weave the projects into prose with inline links rather than dense tables.",
    "showcase" =>
      "Maximalist and impressive. Centered header with name, tagline, and a full row of social badges. Include the github-readme-stats and top-languages widgets, a stats summary table, a shields.io tech-stack section, and a featured-projects table. This is the most visual style — pack it with tasteful imagery."
  }

  @doc "Returns the four supported style keys."
  def styles, do: Map.keys(@style_guide)

  @doc """
  Generates exactly 6 personalisation questions from `context`.
  Returns `{:ok, [String.t()]}` or `{:error, reason}`.
  """
  @spec generate_questions(String.t()) :: {:ok, [String.t()]} | {:error, String.t()}
  def generate_questions(context) do
    prompt = """
    You are helping a developer craft their GitHub profile README.
    Based on the following context, generate exactly 6 insightful questions
    that will help personalise their profile. Questions must be open-ended,
    thought-provoking, and draw out information that is NOT already obvious
    from their CV, GitHub, or website.

    Context:
    #{context}

    Respond with ONLY a JSON array of 6 question strings. No prose, no keys.
    Example: ["First question?", "Second question?"]
    """

    with {:ok, content} <- call(prompt) do
      {:ok, parse_questions(content)}
    end
  end

  @doc """
  Generates the final README markdown from `context`, a `style` key, and the
  user's `answers` (a map of question => answer). Returns `{:ok, markdown}`.
  """
  @spec generate_readme(String.t(), String.t(), map()) ::
          {:ok, String.t()} | {:error, String.t()}
  def generate_readme(context, style, answers) do
    style = to_string(style)
    guide = Map.get(@style_guide, style, @style_guide["minimal"])

    prompt = """
    You are a world-class developer-brand designer who crafts the kind of GitHub
    profile READMEs that get bookmarked and copied. Using the context and answers
    below, produce a beautiful, highly visual GitHub profile README.md in the
    "#{style}" style.

    Context:
    #{context}

    User's answers to personalisation questions:
    #{format_answers(answers)}

    Style guide for "#{style}":
    #{guide}

    Below is a GOLD-STANDARD example of the quality, richness, and visual polish to
    aim for. Match this level of craft — do NOT copy its details. Adapt the
    structure to the real person described in the context above.

    --- GOLD-STANDARD EXAMPLE (for quality reference only) ---
    <div align="center">

    # Hi, I'm Jane Doe 👋

    **Senior Backend Engineer · Distributed Systems · Open-Source Maintainer**

    One or two punchy lines describing what they do and the impact they create.

    [![Portfolio](https://img.shields.io/badge/🌍_Portfolio-example.com-black?style=flat-square)](https://example.com)
    [![LinkedIn](https://img.shields.io/badge/LinkedIn-jane--doe-0A66C2?style=flat-square&logo=linkedin&logoColor=white)](https://linkedin.com/in/jane-doe)

    </div>

    ---

    ## 🧑‍💻 About Me
    - 🔭 Currently building **X** at **Y**
    - 🏆 A notable achievement pulled from real context
    - 💬 Ask me about **topics**
    - 📬 Reach me at **email**

    ## 🛠 Tech Stack
    Place every badge in a group on a SINGLE line, separated only by spaces, so
    they flow into a tight grid instead of stacking one-per-row:

    **Languages**
    ![Elixir](https://img.shields.io/badge/Elixir-4B275F?style=flat-square&logo=elixir&logoColor=white) ![JavaScript](https://img.shields.io/badge/JavaScript-F7DF1E?style=flat-square&logo=javascript&logoColor=black)

    ## 📊 GitHub Stats
    [![Stats](https://github-readme-stats.vercel.app/api?username=USERNAME&show_icons=true&theme=default)](https://github.com/USERNAME)
    [![Top Langs](https://github-readme-stats.vercel.app/api/top-langs/?username=USERNAME&layout=compact&langs_count=8&hide=html,css,scss&size_weight=0.5&count_weight=0.5)](https://github.com/USERNAME)

    ## 🚀 Featured Projects
    | Project | Description | Stack |
    |---|---|---|
    | [Name](url) | What it does | Tech |

    ## 📫 Let's Connect
    Contact lines pulled from real context.
    --- END EXAMPLE ---

    Sections to include (mine the context deeply — most of these will have real
    material to draw on; only skip a section if the context genuinely has nothing
    for it):
    1. Centered header — name, a bold role/tagline line, 1-2 punchy sentences, and
       a row of social/contact badges (portfolio, GitHub, Twitter/X, email, etc.).
    2. About Me — 4-6 emoji bullets covering what they build now, where, focus areas,
       what to ask them about, and a personal touch drawn from their answers.
    3. Tech Stack — grouped shields.io badges (e.g. Languages, Frameworks, Data,
       DevOps/Cloud) built from the languages and tools evident in the CV and repos.
       Lay each group out as a GRID: put all of a group's badges on ONE line
       separated by single spaces (no line breaks or `<br>` between them) so they
       wrap into rows and use the horizontal space, instead of one badge per line.
       Order each group by what the person actually works in most — lead with their
       primary language (per the context and answers), not whatever happens to be
       alphabetical.
    4. Experience highlights — a short, scannable summary of notable roles or impact
       pulled from the CV (companies, what they shipped, scale). Keep it tight.
    5. Featured Projects — a table of their strongest real repositories and/or
       portfolio products, each with a one-line description and stack.
    6. GitHub Stats — github-readme-stats.vercel.app stats and top-languages widgets
       using the real GitHub username from the context. For the top-languages
       widget, GitHub's default ranking counts raw bytes, which badly over-weights
       vendored/generated front-end code (HTML/CSS/minified JS) and misrepresents
       what the person actually writes. Always build the top-langs URL with
       `&hide=html,css,scss&size_weight=0.5&count_weight=0.5` so it blends repo
       count with size and reflects their real primary languages. If the context
       makes clear a primary language (e.g. they "mostly write Elixir"), the
       top-langs card should be consistent with that — never let it contradict the
       Tech Stack ordering.
    7. Writing / Talks / Achievements — include any that genuinely appear in the
       context (articles, hackathon wins, speaking, open-source).
    8. Let's Connect — real contact links, and an optional closing quote.

    Rules:
    - Output GitHub-Flavored Markdown ONLY — no surrounding commentary and no code
      fence wrapping the whole document.
    - Go DEEP and substantial. Aim for a rich, multi-section profile (think 6-9
      sections) — not a thin sketch. Every section should be backed by real detail
      from the context, never filler.
    - Make it VISUAL: a centered `<div align="center">` header, shields.io badges
      (https://img.shields.io) for tech and social links, emoji section headers,
      and tables. Use the `flat-square` badge style consistently.
    - COMMIT HARD to the "#{style}" style — it should be the first thing a reader
      notices. Let it shape the structure, tone, ordering, and visual density per
      the style guide above, not just the wording. A "#{style}" README must read
      and look distinctly "#{style}".
    - Pull the GitHub username from the context and use it in any
      github-readme-stats.vercel.app widgets so they actually render. If you cannot
      find a username, omit the stat widgets rather than using a placeholder.
    - Only include badges/links for accounts that genuinely appear in the context
      (website, email, social handles). Never invent URLs, handles, repos, stats,
      or achievements. If something isn't in the context, leave it out.
    - Weave the user's personalisation answers into the prose so the profile feels
      personal and human, not auto-generated.
    - Use `---` horizontal rules to separate major sections and let the layout breathe.
    """

    with {:ok, content} <- call(prompt) do
      {:ok, strip_outer_fence(content)}
    end
  end

  # --- OpenAI call ---------------------------------------------------------

  defp call(prompt) do
    case api_key() do
      key when key in [nil, ""] ->
        {:error, "OpenAI is not configured (OPENAI_API_KEY is missing)."}

      key ->
        body = %{
          model: model(),
          messages: [%{role: "user", content: prompt}],
          temperature: 0.8
        }

        request =
          Req.post(@endpoint,
            json: body,
            auth: {:bearer, key},
            receive_timeout: 120_000
          )

        handle_response(request)
    end
  end

  defp handle_response({:ok, %{status: 200, body: body}}) do
    case get_in(body, ["choices", Access.at(0), "message", "content"]) do
      content when is_binary(content) and content != "" ->
        {:ok, String.trim(content)}

      _ ->
        {:error, "OpenAI returned an empty response."}
    end
  end

  defp handle_response({:ok, %{status: 401}}),
    do: {:error, "OpenAI rejected the API key (401)."}

  defp handle_response({:ok, %{status: 429}}),
    do: {:error, "OpenAI rate limit reached. Please try again in a moment."}

  defp handle_response({:ok, %{status: status, body: body}}) do
    Logger.warning("OpenAI error #{status}: #{inspect(body)}")
    {:error, "OpenAI returned an error (#{status})."}
  end

  defp handle_response({:error, reason}) do
    Logger.warning("OpenAI request failed: #{inspect(reason)}")
    {:error, "Could not reach OpenAI. Please try again."}
  end

  # --- Parsing helpers -----------------------------------------------------

  defp parse_questions(content) do
    content
    |> strip_outer_fence()
    |> Jason.decode()
    |> case do
      {:ok, list} when is_list(list) ->
        list |> Enum.map(&to_string/1) |> Enum.reject(&(&1 == ""))

      _ ->
        # Fall back to splitting on lines if the model didn't return clean JSON.
        content
        |> String.split("\n", trim: true)
        |> Enum.map(&clean_line/1)
        |> Enum.reject(&(&1 == ""))
    end
  end

  defp clean_line(line) do
    line
    |> String.replace(~r/^\s*[-*\d.]+\s*/, "")
    |> String.trim()
    |> String.trim("\"")
  end

  # Removes a leading/trailing ``` or ```json fence if the model wrapped output.
  defp strip_outer_fence(text) do
    text
    |> String.trim()
    |> String.replace(~r/\A```[a-zA-Z]*\n?/, "")
    |> String.replace(~r/\n?```\z/, "")
    |> String.trim()
  end

  defp format_answers(answers) when is_map(answers) do
    answers
    |> Enum.map(fn {q, a} -> "Q: #{q}\nA: #{a}" end)
    |> Enum.join("\n\n")
  end

  defp format_answers(_), do: ""

  defp api_key, do: Application.get_env(:gitglow, :openai)[:api_key]
  defp model, do: Application.get_env(:gitglow, :openai)[:model] || "gpt-4o"
end
