defmodule Gitglow.Parser.Website do
  @moduledoc """
  Fetches a personal website and extracts its visible text content (capped) to
  give the AI extra context about the developer.
  """

  require Logger

  @max_chars 3_000

  @doc """
  Scrapes visible text from `url`. Returns `{:ok, text}` or `{:error, reason}`.
  Blank input is treated as "nothing to scrape" → `{:ok, ""}`.
  """
  @spec scrape(String.t() | nil) :: {:ok, String.t()} | {:error, String.t()}
  def scrape(url) when url in [nil, ""], do: {:ok, ""}

  def scrape(url) do
    url = normalize(url)

    case Req.get(url, redirect: true, receive_timeout: 15_000, user_agent: "GitGlow") do
      {:ok, %{status: status, body: html}} when status in 200..299 and is_binary(html) ->
        {:ok, extract_text(html)}

      {:ok, %{status: status}} ->
        {:error, "The website returned status #{status}."}

      {:error, reason} ->
        Logger.warning("Website scrape failed for #{url}: #{inspect(reason)}")
        {:error, "Could not reach that website."}
    end
  end

  @doc "Prepends https:// when the scheme is missing."
  @spec normalize(String.t()) :: String.t()
  def normalize(url) do
    url = String.trim(url)

    if String.match?(url, ~r{^https?://}i) do
      url
    else
      "https://" <> url
    end
  end

  defp extract_text(html) do
    case Floki.parse_document(html) do
      {:ok, doc} ->
        doc
        |> Floki.find("p, h1, h2, h3, h4, li, span")
        |> Floki.text(sep: " ")
        |> collapse_whitespace()
        |> String.slice(0, @max_chars)

      _ ->
        ""
    end
  end

  defp collapse_whitespace(text) do
    text
    |> String.replace(~r/\s+/u, " ")
    |> String.trim()
  end
end
