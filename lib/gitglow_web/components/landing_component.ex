defmodule GitglowWeb.Components.Landing do
  @moduledoc "Hero + call-to-action for the GitGlow landing step."
  use Phoenix.Component

  def landing(assigns) do
    ~H"""
    <section class="mx-auto max-w-6xl px-6 py-20 sm:py-28">
      <div class="grid items-center gap-16 lg:grid-cols-2">
        <div class="text-center lg:text-left">
          <h1 class="text-4xl font-bold leading-[1.1] tracking-tight text-ink text-balance sm:text-6xl">
            Create a <span class="text-accent"> GitHub </span> profile that makes people
            <span class="text-accent">want to hire you.</span>
          </h1>
          <p class="mt-6 text-lg leading-relaxed text-ink/60">
            Drop in your CV and GitHub. Get a polished
            <code class="font-mono text-ink/80">README.md</code> that shows off your
            work and makes you stand out — in seconds.
          </p>
          <div class="mt-10 flex flex-col items-center gap-4 sm:flex-row lg:justify-start">
            <button
              phx-click="start"
              class="inline-flex items-center gap-2 rounded-full bg-accent px-8 py-3.5 text-base font-semibold text-white transition hover:bg-accent-dark focus:outline-none focus:ring-2 focus:ring-accent focus:ring-offset-2"
            >
              Build my README
              <span aria-hidden="true">→</span>
            </button>
            <p class="font-mono text-xs text-ink/45">No account. Just markdown.</p>
          </div>
        </div>

        <.readme_preview />
      </div>
    </section>
    """
  end

  defp readme_preview(assigns) do
    ~H"""
    <div class="overflow-hidden rounded-2xl border border-ink/10 bg-white shadow-xl shadow-ink/5">
      <div class="flex items-center gap-1.5 border-b border-ink/5 bg-paper px-4 py-3">
        <span class="h-3 w-3 rounded-full bg-ink/15"></span>
        <span class="h-3 w-3 rounded-full bg-ink/15"></span>
        <span class="h-3 w-3 rounded-full bg-ink/15"></span>
        <span class="ml-3 font-mono text-xs text-ink/40">README.md</span>
      </div>
      <div class="space-y-4 p-6 font-mono text-sm leading-relaxed">
        <p class="text-xl font-bold text-ink"># Hi, I'm Alex 👋</p>
        <p class="text-ink/60">Full-stack engineer building tools developers love.</p>
        <p class="font-semibold text-accent">## What I'm working on</p>
        <div class="space-y-2">
          <div class="h-2.5 w-5/6 rounded bg-ink/10"></div>
          <div class="h-2.5 w-2/3 rounded bg-ink/10"></div>
        </div>
        <p class="font-semibold text-accent">## Tech I use</p>
        <div class="flex flex-wrap gap-2">
          <span class="rounded-md bg-accent/10 px-2 py-1 text-xs text-accent">Elixir</span>
          <span class="rounded-md bg-accent/10 px-2 py-1 text-xs text-accent">Phoenix</span>
          <span class="rounded-md bg-accent/10 px-2 py-1 text-xs text-accent">React</span>
          <span class="rounded-md bg-accent/10 px-2 py-1 text-xs text-accent">Postgres</span>
        </div>
      </div>
    </div>
    """
  end
end
