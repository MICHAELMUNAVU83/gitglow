defmodule GitglowWeb.Components.Generating do
  @moduledoc "Loader shown while OpenAI synthesises the final README."
  use Phoenix.Component

  def generating(assigns) do
    ~H"""
    <section class="max-w-md mx-auto py-24 text-center">
      <div class="mx-auto mb-8 h-16 w-16 animate-pulse-ring rounded-full border-4 border-accent/30 border-t-accent">
      </div>
      <h2 class="text-2xl font-bold text-ink">Crafting your profile…</h2>
      <p class="mt-4 text-ink/60">
        Weaving your CV, repos, and answers into a README worth showing off.
      </p>
    </section>
    """
  end
end
