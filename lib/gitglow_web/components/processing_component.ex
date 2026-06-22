defmodule GitglowWeb.Components.Processing do
  @moduledoc "Animated progress indicator while context is gathered + questions generated."
  use Phoenix.Component

  def processing(assigns) do
    ~H"""
    <section class="max-w-md mx-auto py-24 text-center">
      <div class="mx-auto mb-8 h-16 w-16 animate-pulse-ring rounded-full border-4 border-accent/30 border-t-accent">
      </div>
      <h2 class="text-2xl font-bold text-ink">Reading your story…</h2>
      <ul class="mt-8 space-y-3 text-left font-mono text-sm text-ink/60">
        <li class="flex items-center gap-2">
          <span class="text-accent">›</span> Extracting text from your CV
        </li>
        <li class="flex items-center gap-2">
          <span class="text-accent">›</span> Pulling your GitHub repos & stats
        </li>
        <li class="flex items-center gap-2">
          <span class="text-accent">›</span> Scanning your website
        </li>
        <li class="flex items-center gap-2">
          <span class="text-accent">›</span> Crafting personalised questions
        </li>
      </ul>
    </section>
    """
  end
end
