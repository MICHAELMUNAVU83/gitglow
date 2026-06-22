defmodule GitglowWeb.Components.Input do
  @moduledoc "Input step: CV upload, GitHub + website fields, and style picker."
  use Phoenix.Component

  attr :uploads, :map, required: true
  attr :style, :atom, required: true
  attr :error, :string, default: nil

  def input_form(assigns) do
    ~H"""
    <section class="max-w-xl mx-auto py-12">
      <.step_label index="01" title="Tell us about you" />

      <.flash_error :if={@error} message={@error} />

      <form
        phx-submit="generate"
        phx-change="validate"
        class="mt-8 space-y-8"
      >
        <%!-- CV upload --%>
        <div>
          <label class="block text-sm font-semibold text-ink mb-2">
            Your CV <span class="text-ink/40 font-normal">(PDF)</span>
          </label>
          <div
            phx-drop-target={@uploads.cv.ref}
            class="rounded-xl border-2 border-dashed border-ink/15 bg-white px-6 py-8 text-center transition hover:border-accent/50"
          >
            <.live_file_input upload={@uploads.cv} class="sr-only" />
            <label for={@uploads.cv.ref} class="cursor-pointer">
              <p class="text-sm text-ink/70">
                <span class="font-semibold text-accent">Click to upload</span> or drag & drop
              </p>
              <p class="mt-1 font-mono text-xs text-ink/40">PDF up to 8&nbsp;MB</p>
            </label>

            <div :for={entry <- @uploads.cv.entries} class="mt-4 text-left">
              <div class="flex items-center justify-between rounded-lg bg-paper px-3 py-2">
                <span class="font-mono text-xs text-ink/70 truncate">{entry.client_name}</span>
                <button
                  type="button"
                  phx-click="cancel_upload"
                  phx-value-ref={entry.ref}
                  class="text-ink/40 hover:text-red-500 text-sm"
                  aria-label="Remove file"
                >
                  ✕
                </button>
              </div>
              <p
                :for={err <- upload_errors(@uploads.cv, entry)}
                class="mt-1 text-xs text-red-500"
              >
                {error_to_string(err)}
              </p>
            </div>
          </div>
        </div>

        <%!-- GitHub --%>
        <div>
          <label for="github" class="block text-sm font-semibold text-ink mb-2">
            GitHub username or URL <span class="text-red-500">*</span>
          </label>
          <input
            type="text"
            name="github"
            id="github"
            required
            placeholder="torvalds"
            class="block w-full rounded-lg border-ink/15 bg-white px-4 py-2.5 text-ink shadow-sm focus:border-accent focus:ring-accent font-mono text-sm"
          />
        </div>

        <%!-- Website --%>
        <div>
          <label for="website" class="block text-sm font-semibold text-ink mb-2">
            Personal website <span class="text-ink/40 font-normal">(optional)</span>
          </label>
          <input
            type="text"
            name="website"
            id="website"
            placeholder="example.com"
            class="block w-full rounded-lg border-ink/15 bg-white px-4 py-2.5 text-ink shadow-sm focus:border-accent focus:ring-accent font-mono text-sm"
          />
        </div>

        <%!-- Style picker --%>
        <div>
          <span class="block text-sm font-semibold text-ink mb-3">README style</span>
          <div class="grid grid-cols-2 gap-3">
            <.style_card
              :for={{key, vibe} <- styles()}
              key={key}
              vibe={vibe}
              selected={@style == key}
            />
          </div>
        </div>

        <button
          type="submit"
          class="w-full rounded-full bg-accent px-8 py-3.5 text-base font-semibold text-white shadow-lg shadow-accent/20 transition hover:bg-accent-dark focus:outline-none focus:ring-2 focus:ring-accent focus:ring-offset-2"
        >
          Generate my README →
        </button>
      </form>
    </section>
    """
  end

  attr :key, :atom, required: true
  attr :vibe, :string, required: true
  attr :selected, :boolean, required: true

  defp style_card(assigns) do
    ~H"""
    <button
      type="button"
      phx-click="set_style"
      phx-value-style={@key}
      class={[
        "text-left rounded-xl border p-4 transition",
        @selected && "border-accent bg-accent/5 ring-1 ring-accent",
        !@selected && "border-ink/10 bg-white hover:border-ink/25"
      ]}
    >
      <span class="font-mono text-sm font-semibold capitalize text-ink">{@key}</span>
      <span class="mt-1 block text-xs text-ink/50 leading-snug">{@vibe}</span>
    </button>
    """
  end

  attr :index, :string, required: true
  attr :title, :string, required: true

  def step_label(assigns) do
    ~H"""
    <div class="flex items-center gap-3">
      <span class="font-mono text-sm text-accent">{@index}</span>
      <span class="h-px flex-1 bg-ink/10"></span>
      <h2 class="text-xl font-bold text-ink">{@title}</h2>
    </div>
    """
  end

  attr :message, :string, required: true

  def flash_error(assigns) do
    ~H"""
    <div class="mt-6 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
      {@message}
    </div>
    """
  end

  defp styles do
    [
      {:minimal, "Clean white space, essentials only."},
      {:hacker, "Terminal aesthetic, ASCII header, raw."},
      {:story, "Narrative-driven, warm, personal."},
      {:showcase, "Badges, stats, projects up front."}
    ]
  end

  defp error_to_string(:too_large), do: "File is too large (max 8 MB)."
  defp error_to_string(:too_many_files), do: "Only one file allowed."
  defp error_to_string(:not_accepted), do: "Only PDF files are accepted."
  defp error_to_string(_), do: "Invalid file."
end
