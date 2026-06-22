defmodule Gitglow.AI do
  @moduledoc """
  Thin wrapper around the OpenAI Chat Completions API for the two AI steps:

    * `generate_questions/1` — produce personalisation questions from context
    * `generate_readme/3`    — synthesise the final README from context + answers
  """

  require Logger

  @endpoint "https://api.openai.com/v1/chat/completions"
  @style_guide %{
    "minimal" => "Clean white space, short punchy lines, essentials only. No badges, no fluff.",
    "hacker" =>
      "Terminal aesthetic. Open with an ASCII-art header in a fenced code block. Raw and technical, command-line flavoured.",
    "story" =>
      "Narrative-driven and warm. Reads like a personal blog intro — first person, a clear arc, personality.",
    "showcase" =>
      "Project-heavy. Lead with shields.io badges for the tech stack, a projects table, and GitHub stats widgets."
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
    You are a professional developer-brand writer. Using the context and answers
    below, generate a stunning GitHub profile README.md in the "#{style}" style.

    Context:
    #{context}

    User's answers to personalisation questions:
    #{format_answers(answers)}

    Style guide for "#{style}":
    #{guide}

    Rules:
    - Output GitHub-Flavored Markdown ONLY — no surrounding commentary, no code
      fence around the whole document.
    - Be concise and impactful; every line should earn its place.
    - Include: a strong intro, tech stack, top projects, and a fun fact or quote.
    - Use real details from the context. Do NOT invent facts or use placeholder
      text like "[Your Name]".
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
