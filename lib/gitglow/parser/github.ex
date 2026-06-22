defmodule Gitglow.Parser.GitHub do
  @moduledoc """
  Fetches a developer's public profile and top repositories from the GitHub REST
  API. A `GITHUB_TOKEN` (optional) raises the rate limit from 60 to 5000 req/hr.
  """

  require Logger

  @base "https://api.github.com"

  @doc """
  Fetches profile + top repos for `username_or_url`.

  Accepts a bare username (`"torvalds"`) or a full profile URL
  (`"https://github.com/torvalds"`). Returns `{:ok, map}` or `{:error, reason}`.
  """
  @spec fetch(String.t()) :: {:ok, map()} | {:error, String.t()}
  def fetch(username_or_url) do
    username = normalize(username_or_url)

    cond do
      username == "" ->
        {:error, "Please enter a GitHub username."}

      true ->
        with {:ok, profile} <- get("/users/#{username}"),
             {:ok, repos} <-
               get("/users/#{username}/repos?sort=pushed&direction=desc&per_page=100") do
          {:ok,
           %{
             login: profile["login"],
             name: profile["name"],
             bio: profile["bio"],
             location: profile["location"],
             blog: profile["blog"],
             company: profile["company"],
             twitter_username: profile["twitter_username"],
             public_repos: profile["public_repos"],
             followers: profile["followers"],
             following: profile["following"],
             avatar_url: profile["avatar_url"],
             html_url: profile["html_url"],
             repos: top_repos(repos)
           }}
        end
    end
  end

  @doc "Strips a profile URL down to its username and removes stray whitespace/slashes."
  @spec normalize(String.t()) :: String.t()
  def normalize(input) do
    input
    |> to_string()
    |> String.trim()
    |> String.replace(~r{^https?://(www\.)?github\.com/}i, "")
    |> String.trim("/")
    |> String.split("/")
    |> List.first()
    |> to_string()
    |> String.trim()
  end

  # GitHub's API can't sort by stars, so we pull the most recently active repos
  # and rank them by stars client-side, surfacing the strongest work first while
  # excluding forks.
  defp top_repos(repos) do
    repos
    |> List.wrap()
    |> Enum.reject(&(&1["fork"] == true))
    |> Enum.sort_by(&(&1["stargazers_count"] || 0), :desc)
    |> Enum.take(8)
    |> Enum.map(&summarise_repo/1)
  end

  defp summarise_repo(r) do
    %{
      name: r["name"],
      description: r["description"],
      language: r["language"],
      stars: r["stargazers_count"],
      forks: r["forks_count"],
      url: r["html_url"]
    }
  end

  defp get(path) do
    case Req.get(@base <> path, headers: headers(), receive_timeout: 15_000) do
      {:ok, %{status: 200, body: body}} ->
        {:ok, body}

      {:ok, %{status: 404}} ->
        {:error, "That GitHub user could not be found. Double-check the username."}

      {:ok, %{status: 403, headers: h}} ->
        if rate_limited?(h) do
          {:error, "GitHub rate limit reached. Add a GITHUB_TOKEN or try again later."}
        else
          {:error, "GitHub denied the request (403)."}
        end

      {:ok, %{status: status}} ->
        {:error, "GitHub returned an unexpected status (#{status})."}

      {:error, reason} ->
        Logger.warning("GitHub request failed: #{inspect(reason)}")
        {:error, "Could not reach GitHub. Check your connection and try again."}
    end
  end

  defp rate_limited?(headers) do
    headers
    |> Enum.any?(fn {k, v} ->
      String.downcase(k) == "x-ratelimit-remaining" and to_string(v) =~ "0"
    end)
  end

  defp headers do
    base = [
      {"accept", "application/vnd.github+json"},
      {"user-agent", "GitGlow"}
    ]

    case token() do
      nil -> base
      "" -> base
      token -> [{"authorization", "Bearer #{token}"} | base]
    end
  end

  defp token, do: Application.get_env(:gitglow, :github)[:token]
end
