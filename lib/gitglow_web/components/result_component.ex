defmodule GitglowWeb.Components.Result do
  @moduledoc "Final step: rendered Markdown preview + raw copy/download."
  use Phoenix.Component

  import GitglowWeb.Components.Input, only: [step_label: 1]

  attr :readme, :string, required: true
  attr :preview_html, :string, required: true
  attr :view, :atom, default: :preview

  def result(assigns) do
    ~H"""
    <section class="max-w-3xl mx-auto py-12" id="result" phx-hook="ReadmeActions">
      <.step_label index="03" title="Your profile README" />

      <div class="mt-8 flex flex-wrap items-center justify-between gap-3">
        <div class="inline-flex rounded-lg border border-ink/10 bg-white p-1 font-mono text-sm">
          <button
            phx-click="set_view"
            phx-value-view="preview"
            class={tab_class(@view == :preview)}
          >
            Preview
          </button>
          <button
            phx-click="set_view"
            phx-value-view="raw"
            class={tab_class(@view == :raw)}
          >
            Raw .md
          </button>
        </div>

        <div class="flex items-center gap-2">
          <button
            type="button"
            data-action="copy"
            class="rounded-full border border-ink/15 bg-white px-4 py-2 text-sm font-semibold text-ink transition hover:border-accent hover:text-accent"
          >
            Copy
          </button>
          <button
            type="button"
            data-action="download"
            class="rounded-full bg-accent px-4 py-2 text-sm font-semibold text-white transition hover:bg-accent-dark"
          >
            Download .md
          </button>
        </div>
      </div>

      <%!-- Hidden source of truth for the JS hook (copy + download). --%>
      <textarea id="readme-raw" class="hidden">{@readme}</textarea>

      <div class="mt-6 overflow-hidden rounded-2xl border border-ink/10 bg-white shadow-sm">
        <div class="flex items-center gap-2 border-b border-ink/10 bg-paper px-4 py-2.5">
          <span class="h-3 w-3 rounded-full bg-red-400"></span>
          <span class="h-3 w-3 rounded-full bg-yellow-400"></span>
          <span class="h-3 w-3 rounded-full bg-green-400"></span>
          <span class="ml-2 font-mono text-xs text-ink/40">README.md</span>
        </div>

        <div :if={@view == :preview} class="prose prose-slate max-w-none p-6 sm:p-8">
          {Phoenix.HTML.raw(@preview_html)}
        </div>

        <pre
          :if={@view == :raw}
          class="overflow-x-auto p-6 sm:p-8 font-mono text-sm text-ink/80 whitespace-pre-wrap"
        >{@readme}</pre>
      </div>

      <div class="mt-8 text-center">
        <button
          phx-click="restart"
          class="rounded-full px-6 py-3 text-sm font-semibold text-ink/60 transition hover:text-ink"
        >
          ← Start over
        </button>
      </div>
    </section>
    """
  end

  defp tab_class(active?) do
    [
      "rounded-md px-4 py-1.5 transition",
      active? && "bg-accent text-white",
      !active? && "text-ink/60 hover:text-ink"
    ]
  end
end
