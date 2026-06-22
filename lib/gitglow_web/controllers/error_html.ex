defmodule GitglowWeb.ErrorHTML do
  @moduledoc """
  This module is invoked by your endpoint in case of errors on HTML requests.

  See config/config.exs.
  """
  use GitglowWeb, :html

  embed_templates "error_html/*"

  def render(template, _assigns) do
    Phoenix.Controller.status_message_from_template(template)
  end

  attr :code, :string, required: true
  attr :eyebrow, :string, required: true
  attr :title, :string, required: true
  attr :description, :string, required: true
  attr :tips, :list, default: []
  attr :show_retry, :boolean, default: false

  def error_page(assigns) do
    ~H"""
    <main class="relative isolate min-h-screen overflow-hidden bg-paper text-ink">
      <div class="absolute inset-0 bg-[radial-gradient(circle_at_top_left,_rgba(79,70,229,0.18),_transparent_36%),radial-gradient(circle_at_bottom_right,_rgba(26,26,46,0.08),_transparent_28%)]">
      </div>
      <div class="absolute inset-x-0 top-0 h-px bg-gradient-to-r from-transparent via-accent/50 to-transparent">
      </div>

      <div class="relative mx-auto flex min-h-screen max-w-6xl items-center px-6 py-16 sm:px-8 lg:px-12">
        <div class="grid w-full gap-10 lg:grid-cols-[minmax(0,1.15fr)_22rem] lg:gap-14">
          <section class="space-y-8">
            <a
              href={~p"/"}
              class="inline-flex items-center gap-3 rounded-full border border-ink/10 bg-white/85 px-4 py-2 shadow-sm shadow-ink/5 backdrop-blur"
            >
              <span class="flex h-10 w-10 items-center justify-center rounded-2xl bg-accent text-sm font-black text-white">
                G
              </span>
              <span class="text-left">
                <span class="block text-sm font-semibold tracking-tight">GitGlow</span>
                <span class="block font-mono text-[11px] uppercase tracking-[0.3em] text-ink/45">
                  Error page
                </span>
              </span>
            </a>

            <div class="space-y-5">
              <p class="font-mono text-sm uppercase tracking-[0.35em] text-accent">{@eyebrow}</p>
              <h1 class="max-w-3xl text-4xl font-bold leading-[1.05] tracking-tight text-balance sm:text-6xl">
                {@title}
              </h1>
              <p class="max-w-2xl text-lg leading-relaxed text-ink/65 sm:text-xl">
                {@description}
              </p>
            </div>

            <div class="flex flex-col gap-4 sm:flex-row sm:items-center">
              <a
                href={~p"/"}
                class="inline-flex items-center justify-center gap-2 rounded-full bg-accent px-7 py-3.5 text-base font-semibold text-white transition hover:bg-accent-dark focus:outline-none focus:ring-2 focus:ring-accent focus:ring-offset-2"
              >
                Back to GitGlow
                <span aria-hidden="true">→</span>
              </a>

              <a
                :if={@show_retry && assigns[:conn]}
                href={retry_path(@conn)}
                class="inline-flex items-center justify-center rounded-full border border-ink/10 bg-white/80 px-7 py-3.5 text-base font-semibold text-ink transition hover:border-ink/20 hover:bg-white"
              >
                Try again
              </a>
            </div>
          </section>

          <aside class="overflow-hidden rounded-[2rem] border border-ink/10 bg-white/90 shadow-2xl shadow-ink/10 backdrop-blur">
            <div class="border-b border-ink/8 bg-paper px-6 py-4">
              <p class="font-mono text-xs uppercase tracking-[0.3em] text-ink/45">Status report</p>
            </div>

            <div class="space-y-6 p-6 sm:p-8">
              <div>
                <p class="font-mono text-sm uppercase tracking-[0.3em] text-ink/40">HTTP</p>
                <p class="mt-3 text-6xl font-bold tracking-tight text-ink">{@code}</p>
              </div>

              <div :if={assigns[:conn]} class="rounded-2xl border border-ink/8 bg-paper px-4 py-3">
                <p class="font-mono text-xs uppercase tracking-[0.3em] text-ink/40">Request path</p>
                <p class="mt-2 break-all font-mono text-sm text-ink/70">{retry_path(@conn)}</p>
              </div>

              <div class="space-y-3">
                <p class="text-sm font-semibold uppercase tracking-[0.18em] text-ink/55">
                  What you can do
                </p>
                <ul class="space-y-3 text-sm leading-relaxed text-ink/65">
                  <li :for={tip <- @tips} class="flex gap-3">
                    <span class="mt-1.5 h-2 w-2 shrink-0 rounded-full bg-accent"></span>
                    <span>{tip}</span>
                  </li>
                </ul>
              </div>
            </div>
          </aside>
        </div>
      </div>
    </main>
    """
  end

  defp retry_path(conn) do
    case conn.query_string do
      "" -> conn.request_path
      query_string -> conn.request_path <> "?" <> query_string
    end
  end
end
