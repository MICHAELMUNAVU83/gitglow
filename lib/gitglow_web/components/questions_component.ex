defmodule GitglowWeb.Components.Questions do
  @moduledoc "AI-generated personalisation Q&A form."
  use Phoenix.Component

  import GitglowWeb.Components.Input, only: [step_label: 1]

  attr :questions, :list, required: true
  attr :answers, :map, required: true
  attr :cv_text, :string, default: nil

  def questions(assigns) do
    ~H"""
    <section class="max-w-xl mx-auto py-12">
      <.step_label index="02" title="A few sharp questions" />
      <p class="mt-4 text-ink/60">
        These are based on your CV, GitHub, and website, so we can fill in the
        gaps your profile does not already spell out. Skip any that do not fit.
      </p>
      <p :if={String.trim(@cv_text || "") != ""} class="mt-3 rounded-xl border border-accent/15 bg-accent/5 px-4 py-3 text-sm text-ink/70">
        We extracted text from your uploaded CV and used it in the analysis.
      </p>

      <form phx-submit="submit_answers" class="mt-8 space-y-6">
        <div :for={{question, idx} <- Enum.with_index(@questions)} class="space-y-2">
          <label for={"q-#{idx}"} class="flex gap-2 text-sm font-semibold text-ink">
            <span class="font-mono text-accent">{pad(idx + 1)}</span>
            <span>{question}</span>
          </label>
          <textarea
            id={"q-#{idx}"}
            name={"answers[#{question}]"}
            rows="2"
            class="block w-full rounded-lg border-ink/15 bg-white px-4 py-2.5 text-ink shadow-sm focus:border-accent focus:ring-accent text-sm"
          >{Map.get(@answers, question, "")}</textarea>
        </div>

        <div class="flex items-center gap-3 pt-2">
          <button
            type="button"
            phx-click="restart"
            class="rounded-full px-5 py-3 text-sm font-semibold text-ink/60 transition hover:text-ink"
          >
            ← Start over
          </button>
          <button
            type="submit"
            class="flex-1 rounded-full bg-accent px-8 py-3.5 text-base font-semibold text-white shadow-lg shadow-accent/20 transition hover:bg-accent-dark focus:outline-none focus:ring-2 focus:ring-accent focus:ring-offset-2"
          >
            Generate README →
          </button>
        </div>
      </form>
    </section>
    """
  end

  defp pad(n), do: String.pad_leading(Integer.to_string(n), 2, "0")
end
