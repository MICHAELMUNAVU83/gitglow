defmodule Gitglow.ReadmeBuilder do
  @moduledoc """
  Orchestrates the GitGlow pipeline: it gathers context from the CV, GitHub, and
  website parsers, then assembles a single context string the `Gitglow.AI` module
  uses to generate questions and the final README.
  """

  alias Gitglow.Parser.{CV, GitHub, Website}

  @doc """
  Gathers all available context concurrently.

  `inputs` is a map with optional keys:

    * `:cv_path`  — path to an uploaded PDF
    * `:github`   — GitHub username or profile URL
    * `:website`  — personal website URL

  GitHub is required (it must resolve), since it's the backbone of the profile.
  Returns `{:ok, %{context: string, github_data: map}}` or `{:error, reason}`.
  """
  @spec gather(map()) :: {:ok, map()} | {:error, String.t()}
  def gather(inputs) do
    cv_task = Task.async(fn -> maybe_cv(inputs[:cv_path]) end)
    site_task = Task.async(fn -> Website.scrape(inputs[:website]) end)
    github_result = GitHub.fetch(inputs[:github] || "")

    cv_result = Task.await(cv_task, 30_000)
    site_result = Task.await(site_task, 30_000)

    case github_result do
      {:ok, github_data} ->
        cv_text = unwrap(cv_result)
        website_text = unwrap(site_result)

        context = build_context(cv_text, github_data, website_text)
        {:ok, %{context: context, github_data: github_data, cv_text: cv_text}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc "Assembles the human-readable context block sent to the AI."
  @spec build_context(String.t() | nil, map(), String.t() | nil) :: String.t()
  def build_context(cv_text, github_data, website_text) do
    [
      github_section(github_data),
      section("CV / RESUME", cv_text),
      section("PERSONAL WEBSITE", website_text)
    ]
    |> Enum.reject(&(&1 == ""))
    |> Enum.join("\n\n")
  end

  defp github_section(data) do
    repo_list = Map.get(data, :repos, [])

    repos =
      repo_list
      |> Enum.map(fn r ->
        stars = if r.stars, do: " (★#{r.stars})", else: ""
        lang = if r.language, do: " [#{r.language}]", else: ""
        desc = if r.description, do: " — #{r.description}", else: ""
        "  - #{r.name}#{lang}#{stars}#{desc}"
      end)
      |> Enum.join("\n")

    """
    ## GITHUB PROFILE
    Username: #{data[:login]}
    Name: #{data[:name] || "(not set)"}
    Bio: #{data[:bio] || "(not set)"}
    Location: #{data[:location] || "(not set)"}
    Company: #{data[:company] || "(not set)"}
    Website/blog: #{present(data[:blog])}
    Twitter/X: #{present(data[:twitter_username])}
    Profile URL: #{present(data[:html_url])}
    Public repos: #{data[:public_repos]} | Followers: #{data[:followers]} | Following: #{data[:following]}

    Primary languages (ranked by how many repos use them — a better signal of what
    they actually write than GitHub's byte-based language bar):
    #{language_ranking(repo_list)}

    Top repositories:
    #{if repos == "", do: "  (none public)", else: repos}
    """
    |> String.trim()
  end

  # Tallies each repo's primary language so the AI can lead the Tech Stack with
  # what the person actually writes most, rather than trusting GitHub's byte count
  # (which over-weights vendored/generated front-end code).
  defp language_ranking(repos) do
    repos
    |> Enum.map(& &1.language)
    |> Enum.reject(&(&1 in [nil, ""]))
    |> Enum.frequencies()
    |> Enum.sort_by(fn {_lang, count} -> count end, :desc)
    |> Enum.map(fn {lang, count} -> "  - #{lang}: #{count} repo#{if count == 1, do: "", else: "s"}" end)
    |> case do
      [] -> "  (no language data)"
      lines -> Enum.join(lines, "\n")
    end
  end

  defp section(_title, text) when text in [nil, ""], do: ""

  defp section(title, text) do
    "## #{title}\n#{String.trim(text)}"
  end

  defp maybe_cv(nil), do: {:ok, ""}
  defp maybe_cv(""), do: {:ok, ""}
  defp maybe_cv(path), do: CV.extract(path)

  # Parsers for optional inputs shouldn't fail the whole pipeline; we just drop
  # the context they would have contributed.
  defp unwrap({:ok, text}), do: text
  defp unwrap({:error, _}), do: ""

  defp present(nil), do: "(not set)"
  defp present(""), do: "(not set)"
  defp present(v), do: v
end
