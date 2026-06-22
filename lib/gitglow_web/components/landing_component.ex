defmodule GitglowWeb.Components.Landing do
  @moduledoc "Hero + call-to-action for the GitGlow landing step."
  use Phoenix.Component

  def landing(assigns) do
    ~H"""
    <section class="text-center max-w-2xl mx-auto py-16 sm:py-24">
      <p class="font-mono text-sm tracking-widest uppercase text-accent mb-6">
        CV + GitHub → Profile README
      </p>
      <h1 class="text-4xl sm:text-6xl font-bold tracking-tight text-ink">
        Turn your CV and GitHub into a profile that gets you
        <span class="text-accent">hired.</span>
      </h1>
      <p class="mt-6 text-lg text-ink/60 leading-relaxed">
        GitGlow reads your résumé, your repos, and your website, asks a few sharp
        questions, then crafts a polished
        <code class="font-mono text-ink/80">README.md</code>
        you can drop straight into your GitHub profile.
      </p>
      <div class="mt-10">
        <button
          phx-click="start"
          class="inline-flex items-center gap-2 rounded-full bg-accent px-8 py-3.5 text-base font-semibold text-white shadow-lg shadow-accent/20 transition hover:bg-accent-dark focus:outline-none focus:ring-2 focus:ring-accent focus:ring-offset-2"
        >
          Polish my profile
          <span aria-hidden="true">→</span>
        </button>
      </div>
      <p class="mt-4 font-mono text-xs text-ink/40">No account. No storage. Just markdown.</p>
    </section>
    """
  end
end
