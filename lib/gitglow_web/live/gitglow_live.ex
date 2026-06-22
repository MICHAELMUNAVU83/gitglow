defmodule GitglowWeb.GitGlowLive do
  @moduledoc """
  The entire GitGlow app lives in this single LiveView, driven by a step-based
  state machine:

      :landing → :input → :processing → :questions → :generating → :result

  Each step renders a dedicated function component, giving a multi-step wizard
  feel without any page reloads.
  """
  use GitglowWeb, :live_view

  alias Gitglow.{AI, ReadmeBuilder}

  import GitglowWeb.Components.Landing
  import GitglowWeb.Components.Input
  import GitglowWeb.Components.Processing
  import GitglowWeb.Components.Questions
  import GitglowWeb.Components.Generating
  import GitglowWeb.Components.Result

  @max_file_size 8_000_000

  @impl true
  def mount(_params, _session, socket) do
    {:ok, reset(socket)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <main class="min-h-screen bg-paper text-ink antialiased">
      <div class="mx-auto max-w-5xl px-4 sm:px-6">
        <header class="flex items-center justify-between py-6">
          <button phx-click="restart" class="flex items-center gap-2 font-bold text-lg">
            <span class="text-accent">★</span> GitGlow
          </button>
          <span class="font-mono text-xs text-ink/40 uppercase tracking-widest">
            {phase_label(@step)}
          </span>
        </header>

        <.landing :if={@step == :landing} />
        <.input_form :if={@step == :input} uploads={@uploads} style={@style} error={@error} />
        <.processing :if={@step == :processing} />
        <.questions :if={@step == :questions} questions={@questions} answers={@answers} />
        <.generating :if={@step == :generating} />
        <.result
          :if={@step == :result}
          readme={@readme}
          preview_html={@preview_html}
          view={@view}
        />
      </div>
    </main>
    """
  end

  # --- Navigation events ---------------------------------------------------

  @impl true
  def handle_event("start", _params, socket) do
    {:noreply, assign(socket, step: :input, error: nil)}
  end

  def handle_event("restart", _params, socket) do
    {:noreply, reset(socket)}
  end

  def handle_event("set_style", %{"style" => style}, socket) do
    {:noreply, assign(socket, :style, String.to_existing_atom(style))}
  end

  def handle_event("set_view", %{"view" => view}, socket) do
    {:noreply, assign(socket, :view, String.to_existing_atom(view))}
  end

  # --- Upload events -------------------------------------------------------

  def handle_event("validate", _params, socket), do: {:noreply, socket}

  def handle_event("cancel_upload", %{"ref" => ref}, socket) do
    {:noreply, cancel_upload(socket, :cv, ref)}
  end

  # --- Pipeline kick-off ---------------------------------------------------

  def handle_event("generate", params, socket) do
    github = String.trim(params["github"] || "")

    if github == "" do
      {:noreply, assign(socket, :error, "A GitHub username is required.")}
    else
      cv_path = consume_cv(socket)

      inputs = %{
        cv_path: cv_path,
        github: github,
        website: String.trim(params["website"] || "")
      }

      socket =
        socket
        |> assign(step: :processing, error: nil, cv_path: cv_path)
        |> start_async(:pipeline, fn -> run_pipeline(inputs) end)

      {:noreply, socket}
    end
  end

  def handle_event("submit_answers", params, socket) do
    answers = Map.get(params, "answers", %{})
    context = socket.assigns.context
    style = socket.assigns.style

    socket =
      socket
      |> assign(step: :generating, answers: answers, error: nil)
      |> start_async(:readme, fn -> AI.generate_readme(context, style, answers) end)

    {:noreply, socket}
  end

  # --- Async results -------------------------------------------------------

  @impl true
  def handle_async(:pipeline, {:ok, {:ok, data}}, socket) do
    cleanup_cv(socket.assigns.cv_path)

    {:noreply,
     assign(socket,
       step: :questions,
       context: data.context,
       github_data: data.github_data,
       questions: data.questions,
       cv_path: nil
     )}
  end

  def handle_async(:pipeline, {:ok, {:error, reason}}, socket) do
    cleanup_cv(socket.assigns.cv_path)
    {:noreply, assign(socket, step: :input, error: reason, cv_path: nil)}
  end

  def handle_async(:pipeline, {:exit, reason}, socket) do
    cleanup_cv(socket.assigns.cv_path)
    require Logger
    Logger.error("Pipeline crashed: #{inspect(reason)}")
    {:noreply, assign(socket, step: :input, error: unexpected_error(), cv_path: nil)}
  end

  def handle_async(:readme, {:ok, {:ok, markdown}}, socket) do
    {:noreply,
     assign(socket,
       step: :result,
       readme: markdown,
       preview_html: render_markdown(markdown),
       view: :preview
     )}
  end

  def handle_async(:readme, {:ok, {:error, reason}}, socket) do
    {:noreply, assign(socket, step: :questions, error: reason)}
  end

  def handle_async(:readme, {:exit, reason}, socket) do
    require Logger
    Logger.error("README generation crashed: #{inspect(reason)}")
    {:noreply, assign(socket, step: :questions, error: unexpected_error())}
  end

  # --- Helpers -------------------------------------------------------------

  defp run_pipeline(inputs) do
    with {:ok, %{context: context, github_data: github_data}} <- ReadmeBuilder.gather(inputs),
         {:ok, questions} <- AI.generate_questions(context) do
      {:ok, %{context: context, github_data: github_data, questions: questions}}
    end
  end

  defp consume_cv(socket) do
    socket
    |> consume_uploaded_entries(:cv, fn %{path: path}, entry ->
      dest = Path.join(System.tmp_dir!(), "gitglow_#{entry.uuid}.pdf")
      File.cp!(path, dest)
      {:ok, dest}
    end)
    |> List.first()
  end

  defp cleanup_cv(nil), do: :ok
  defp cleanup_cv(path), do: File.rm(path)

  defp render_markdown(markdown) do
    case Earmark.as_html(markdown, compact_output: true) do
      {:ok, html, _} -> html
      {:error, html, _} -> html
    end
  end

  defp reset(socket) do
    socket
    |> assign(
      step: :landing,
      style: :minimal,
      view: :preview,
      error: nil,
      context: nil,
      github_data: %{},
      questions: [],
      answers: %{},
      readme: nil,
      preview_html: nil,
      cv_path: nil
    )
    |> allow_upload(:cv, accept: ~w(.pdf), max_entries: 1, max_file_size: @max_file_size)
  end

  defp unexpected_error,
    do: "Something went wrong while building your profile. Please try again."

  defp phase_label(:landing), do: "Welcome"
  defp phase_label(:input), do: "Step 1 — Input"
  defp phase_label(:processing), do: "Analysing"
  defp phase_label(:questions), do: "Step 2 — Questions"
  defp phase_label(:generating), do: "Generating"
  defp phase_label(:result), do: "Step 3 — Result"
end
