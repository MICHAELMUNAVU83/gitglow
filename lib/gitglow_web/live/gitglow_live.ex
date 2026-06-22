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
          <button
            phx-click="restart"
            class="flex items-center gap-3 rounded-full px-1 py-1 font-bold text-lg transition hover:opacity-90 focus:outline-none focus:ring-2 focus:ring-accent focus:ring-offset-2"
            aria-label="Restart GitGlow"
          >
            <img
              src={~p"/images/logo.png"}
              alt="GitGlow"
              class="h-9 w-9 rounded-full object-cover shadow-sm"
            />
            <span>GitGlow</span>
          </button>
          <span class="font-mono text-xs text-ink/40 uppercase tracking-widest">
            {phase_label(@step)}
          </span>
        </header>

        <.landing :if={@step == :landing} />
        <.input_form
          :if={@step == :input}
          uploads={@uploads}
          style={@style}
          error={@error}
          input_step={@input_step}
          github={@github}
          website={@website}
          cv_uploaded={@cv_uploaded}
        />
        <.processing :if={@step == :processing} />
        <.questions
          :if={@step == :questions}
          questions={@questions}
          answers={@answers}
          cv_text={@cv_text}
        />
        <.generating :if={@step == :generating} />
        <.result
          :if={@step == :result}
          readme={@readme}
          preview_html={@preview_html}
          view={@view}
        />

        <footer class="py-8 text-center font-mono text-xs text-ink/40">
          Created by
          <a
            href="https://michaelmunavu.com"
            target="_blank"
            rel="noopener noreferrer"
            class="font-semibold text-accent hover:text-accent-dark hover:underline"
          >
            Michael Munavu
          </a>
        </footer>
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

  def handle_event("save_profile_step", params, socket) do
    github = String.trim(params["github"] || "")

    cond do
      github == "" ->
        {:noreply, assign(socket, :error, "A GitHub username or URL is required.")}

      upload_empty?(socket) ->
        {:noreply, assign(socket, :error, "Please upload your CV PDF so we can use it in the analysis.")}

      true ->
        {:noreply,
         assign(socket,
           github: github,
           error: nil,
           input_step: 2
         )}
    end
  end

  def handle_event("save_website_step", params, socket) do
    {:noreply,
     assign(socket,
       website: String.trim(params["website"] || ""),
       error: nil,
       input_step: 3
     )}
  end

  def handle_event("previous_input_step", _params, socket) do
    {:noreply, assign(socket, :input_step, max(socket.assigns.input_step - 1, 1))}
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

  def handle_event("generate", _params, socket) do
    cond do
      socket.assigns.github == "" ->
        {:noreply, assign(socket, :error, "Please add your GitHub username before generating.")}

      upload_empty?(socket) ->
        {:noreply, assign(socket, :error, "Please upload your CV PDF before generating.")}

      true ->
        cv_path = consume_cv(socket)

        inputs = %{
          cv_path: cv_path,
          github: socket.assigns.github,
          website: socket.assigns.website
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
        cv_text: data.cv_text,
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
    with {:ok, %{context: context, github_data: github_data, cv_text: cv_text}} <-
           ReadmeBuilder.gather(inputs),
         {:ok, questions} <- AI.generate_questions(context) do
      {:ok, %{context: context, github_data: github_data, cv_text: cv_text, questions: questions}}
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

  # Lines that are nothing but a block-level HTML wrapper tag. GitHub renders the
  # Markdown nested inside these (e.g. a centered header), but Earmark treats the
  # whole block as raw HTML and leaves the Markdown unrendered. So we keep these
  # wrapper lines as-is and render the Markdown between them separately.
  @html_wrapper_line ~r/^\s*<\/?(div|center|p|details|summary|picture)\b[^>]*>\s*$/i

  defp render_markdown(markdown) do
    markdown
    |> String.split("\n")
    |> Enum.chunk_by(&Regex.match?(@html_wrapper_line, &1))
    |> Enum.map_join("\n", fn lines ->
      if Regex.match?(@html_wrapper_line, hd(lines)) do
        Enum.join(lines, "\n")
      else
        markdown_to_html(Enum.join(lines, "\n"))
      end
    end)
  end

  defp markdown_to_html(markdown) do
    case Earmark.as_html(markdown, compact_output: true) do
      {:ok, html, _} -> html
      {:error, html, _} -> html
    end
  end

  defp handle_cv_progress(:cv, entry, socket) do
    {:noreply, assign(socket, :cv_uploaded, entry.done? or socket.assigns.cv_uploaded)}
  end

  defp reset(socket) do
    socket
    |> assign(
      step: :landing,
      input_step: 1,
      style: :minimal,
      view: :preview,
      error: nil,
      context: nil,
      github: "",
      website: "",
      github_data: %{},
      questions: [],
      answers: %{},
      readme: nil,
      preview_html: nil,
      cv_uploaded: false,
      cv_text: nil,
      cv_path: nil
    )
    |> allow_upload(:cv,
      accept: ~w(.pdf),
      max_entries: 1,
      max_file_size: @max_file_size,
      auto_upload: true,
      progress: &handle_cv_progress/3
    )
  end

  defp unexpected_error,
    do: "Something went wrong while building your profile. Please try again."

  defp phase_label(:landing), do: "Welcome"
  defp phase_label(:input), do: "Step 1 — Setup"
  defp phase_label(:processing), do: "Analysing"
  defp phase_label(:questions), do: "Step 2 — Questions"
  defp phase_label(:generating), do: "Generating"
  defp phase_label(:result), do: "Step 3 — Result"

  defp upload_empty?(socket), do: socket.assigns.uploads.cv.entries == []
end
