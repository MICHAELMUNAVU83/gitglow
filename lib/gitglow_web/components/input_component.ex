defmodule GitglowWeb.Components.Input do
  @moduledoc "Input step: CV upload, GitHub + website fields, and style picker."
  use Phoenix.Component

  attr :uploads, :map, required: true
  attr :style, :atom, required: true
  attr :error, :string, default: nil
  attr :input_step, :integer, required: true
  attr :github, :string, default: ""
  attr :website, :string, default: ""
  attr :cv_uploaded, :boolean, default: false

  def input_form(assigns) do
    ~H"""
    <section class="max-w-3xl mx-auto py-12">
      <.step_label index="01" title="Set up your profile brief" />
      <p class="mt-3 max-w-2xl text-sm text-ink/60">
        We keep this short and guided: first your source material, then an optional
        website, then a style with visible examples.
      </p>

      <div class="mt-6 grid grid-cols-3 gap-3">
        <.progress_pill index="1" label="CV + GitHub" active={@input_step == 1} done={@input_step > 1} />
        <.progress_pill index="2" label="Website" active={@input_step == 2} done={@input_step > 2} />
        <.progress_pill index="3" label="Style" active={@input_step == 3} done={false} />
      </div>

      <.flash_error :if={@error} message={@error} />

      <%= case @input_step do %>
        <% 1 -> %>
          <form phx-submit="save_profile_step" phx-change="validate" class="mt-8 space-y-8">
            <.source_panel uploads={@uploads} cv_uploaded={@cv_uploaded} />

            <div class="rounded-2xl border border-ink/10 bg-white p-5 shadow-sm">
              <label for="github" class="block text-sm font-semibold text-ink mb-2">
                GitHub username or URL <span class="text-red-500">*</span>
              </label>
              <input
                type="text"
                name="github"
                id="github"
                required
                value={@github}
                placeholder="torvalds"
                class="block w-full rounded-lg border-ink/15 bg-paper px-4 py-2.5 text-ink shadow-sm focus:border-accent focus:ring-accent font-mono text-sm"
              />
              <p class="mt-2 text-xs text-ink/50">
                We use this to pull your bio, repos, stars, and languages.
              </p>
            </div>

            <div class="flex justify-end">
              <button
                type="submit"
                class="rounded-full bg-accent px-8 py-3.5 text-base font-semibold text-white shadow-lg shadow-accent/20 transition hover:bg-accent-dark focus:outline-none focus:ring-2 focus:ring-accent focus:ring-offset-2"
              >
                Next: website →
              </button>
            </div>
          </form>

        <% 2 -> %>
          <form phx-submit="save_website_step" class="mt-8 space-y-8">
            <div class="rounded-2xl border border-ink/10 bg-white p-5 shadow-sm">
              <label for="website" class="block text-sm font-semibold text-ink mb-2">
                Personal website <span class="text-ink/40 font-normal">(optional)</span>
              </label>
              <input
                type="text"
                name="website"
                id="website"
                value={@website}
                placeholder="example.com"
                class="block w-full rounded-lg border-ink/15 bg-paper px-4 py-2.5 text-ink shadow-sm focus:border-accent focus:ring-accent font-mono text-sm"
              />
              <p class="mt-2 text-xs text-ink/50">
                If you have a portfolio or blog, we’ll pull extra context from it.
              </p>
            </div>

            <div class="flex items-center justify-between gap-3">
              <button
                type="button"
                phx-click="previous_input_step"
                class="rounded-full px-5 py-3 text-sm font-semibold text-ink/60 transition hover:text-ink"
              >
                ← Back
              </button>
              <button
                type="submit"
                class="rounded-full bg-accent px-8 py-3.5 text-base font-semibold text-white shadow-lg shadow-accent/20 transition hover:bg-accent-dark focus:outline-none focus:ring-2 focus:ring-accent focus:ring-offset-2"
              >
                Next: style →
              </button>
            </div>
          </form>

        <% _ -> %>
          <form phx-submit="generate" class="mt-8 space-y-8">
            <div class="rounded-2xl border border-ink/10 bg-white p-5 shadow-sm">
              <p class="text-sm font-semibold text-ink">Choose a README style</p>
              <p class="mt-2 text-sm text-ink/60">
                Each option below includes a tiny sample so you can see the tone before
                we generate anything.
              </p>
            </div>

            <div class="grid gap-4 sm:grid-cols-2">
              <.style_card
                :for={style <- styles()}
                key={style.key}
                title={style.title}
                vibe={style.vibe}
                sample={style.sample}
                selected={@style == style.key}
              />
            </div>

            <div class="rounded-2xl border border-ink/10 bg-white p-5 shadow-sm">
              <p class="text-xs font-mono uppercase tracking-widest text-ink/40">Selected style preview</p>
              <pre class="mt-3 overflow-x-auto whitespace-pre-wrap font-mono text-sm text-ink/75">{selected_style_sample(@style)}</pre>
            </div>

            <div class="flex items-center justify-between gap-3">
              <button
                type="button"
                phx-click="previous_input_step"
                class="rounded-full px-5 py-3 text-sm font-semibold text-ink/60 transition hover:text-ink"
              >
                ← Back
              </button>
              <button
                type="submit"
                class="rounded-full bg-accent px-8 py-3.5 text-base font-semibold text-white shadow-lg shadow-accent/20 transition hover:bg-accent-dark focus:outline-none focus:ring-2 focus:ring-accent focus:ring-offset-2"
              >
                Generate my README →
              </button>
            </div>
          </form>
      <% end %>
    </section>
    """
  end

  attr :key, :atom, required: true
  attr :title, :string, required: true
  attr :vibe, :string, required: true
  attr :sample, :string, required: true
  attr :selected, :boolean, required: true

  defp style_card(assigns) do
    ~H"""
    <button
      type="button"
      phx-click="set_style"
      phx-value-style={@key}
      class={[
        "text-left rounded-2xl border p-4 transition",
        @selected && "border-accent bg-accent/5 ring-1 ring-accent",
        !@selected && "border-ink/10 bg-white hover:border-ink/25"
      ]}
    >
      <div class="flex items-start justify-between gap-3">
        <div>
          <span class="block font-mono text-sm font-semibold capitalize text-ink">{@title}</span>
          <span class="mt-1 block text-xs text-ink/50 leading-snug">{@vibe}</span>
        </div>
        <span
          :if={@selected}
          class="rounded-full bg-accent px-2.5 py-1 text-[10px] font-bold uppercase tracking-widest text-white"
        >
          Selected
        </span>
      </div>
      <pre class="mt-4 rounded-xl bg-paper/70 px-3 py-3 font-mono text-[11px] leading-5 text-ink/70 whitespace-pre-wrap">{String.trim(@sample)}</pre>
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

  attr :index, :string, required: true
  attr :label, :string, required: true
  attr :active, :boolean, required: true
  attr :done, :boolean, required: true

  def progress_pill(assigns) do
    ~H"""
    <div
      class={[
        "rounded-2xl border px-4 py-3 text-left",
        @active && "border-accent bg-accent/5",
        @done && !@active && "border-emerald-200 bg-emerald-50",
        !@active && !@done && "border-ink/10 bg-white"
      ]}
    >
      <div class="flex items-center justify-between gap-3">
        <span class="font-mono text-[11px] tracking-[0.2em] uppercase text-ink/40">
          Step {@index}
        </span>
        <span
          class={[
            "h-2.5 w-2.5 rounded-full",
            @active && "bg-accent",
            @done && !@active && "bg-emerald-500",
            !@active && !@done && "bg-ink/15"
          ]}
        />
      </div>
      <p class="mt-2 text-sm font-semibold text-ink">{@label}</p>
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
      %{
        key: :minimal,
        title: "Minimal",
        vibe: "Clean white space, essentials only.",
        sample: """
        Hi, I'm Alex.
        I build dependable products with Elixir and Phoenix.
        Selected work, concise skills, done.
        """
      },
      %{
        key: :hacker,
        title: "Hacker",
        vibe: "Terminal aesthetic, ASCII header, raw.",
        sample: """
        $ whoami
        Alex
        $ stack
        Elixir • Phoenix • Postgres
        $ mission
        Ship useful things fast.
        """
      },
      %{
        key: :story,
        title: "Story",
        vibe: "Narrative-driven, warm, personal.",
        sample: """
        I’m a developer who likes turning messy ideas into simple systems.
        I care about clarity, momentum, and shipping work people can feel.
        """
      },
      %{
        key: :showcase,
        title: "Showcase",
        vibe: "Badges, stats, projects up front.",
        sample: """
        [badges] [stats] [top projects]
        Quick bio, featured repos, and proof of impact.
        """
      }
    ]
  end

  defp selected_style_sample(style) do
    styles()
    |> Enum.find(&(&1.key == style))
    |> case do
      nil -> hd(styles()).sample
      style -> style.sample
    end
    |> String.trim()
  end

  defp source_panel(assigns) do
    ~H"""
    <div class="rounded-2xl border border-ink/10 bg-white p-5 shadow-sm">
      <label class="block text-sm font-semibold text-ink mb-2">
        Your CV <span class="text-ink/40 font-normal">(PDF)</span>
      </label>
      <p class="text-sm text-ink/60">
        We extract the text from your PDF and use it in the AI analysis, so your README
        reflects the experience that is already on your CV.
      </p>
      <div
        :if={@cv_uploaded}
        class="mt-4 rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-800"
      >
        CV uploaded and ready. Add your GitHub details to continue.
      </div>
      <div
        phx-drop-target={@uploads.cv.ref}
        class="mt-4 rounded-xl border-2 border-dashed border-ink/15 bg-paper px-6 py-8 text-center transition hover:border-accent/50"
      >
        <.live_file_input upload={@uploads.cv} class="sr-only" />
        <label for={@uploads.cv.ref} class="cursor-pointer">
          <p class="text-sm text-ink/70">
            <span class="font-semibold text-accent">Click to upload</span> or drag & drop
          </p>
          <p class="mt-1 font-mono text-xs text-ink/40">PDF up to 8&nbsp;MB</p>
        </label>

        <div :for={entry <- @uploads.cv.entries} class="mt-4 text-left">
          <div class="flex items-center justify-between rounded-lg bg-white px-3 py-2">
            <span class="font-mono text-xs text-ink/70 truncate">{entry.client_name}</span>
            <span class="rounded-full bg-accent/10 px-2 py-1 font-mono text-[10px] uppercase tracking-widest text-accent">
              Used in analysis
            </span>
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
    """
  end

  defp error_to_string(:too_large), do: "File is too large (max 8 MB)."
  defp error_to_string(:too_many_files), do: "Only one file allowed."
  defp error_to_string(:not_accepted), do: "Only PDF files are accepted."
  defp error_to_string(_), do: "Invalid file."
end
