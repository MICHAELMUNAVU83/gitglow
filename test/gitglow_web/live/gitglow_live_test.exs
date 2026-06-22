defmodule GitglowWeb.GitGlowLiveTest do
  use GitglowWeb.ConnCase

  import Phoenix.LiveViewTest

  test "renders the landing hero", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/")
    assert html =~ "Polish my profile"
    assert html =~ "GitGlow"
  end

  test "CTA advances to the input step", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    html =
      view
      |> element("button", "Polish my profile")
      |> render_click()

    assert html =~ "Tell us about you"
    assert html =~ "GitHub username or URL"
  end

  test "selecting a style highlights it", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    render_click(element(view, "button", "Polish my profile"))

    html = render_click(view, "set_style", %{"style" => "hacker"})
    assert html =~ "ring-accent"
  end

  test "submitting without a GitHub username shows an error", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    render_click(element(view, "button", "Polish my profile"))

    html = render_submit(view, "generate", %{"github" => "", "website" => ""})
    assert html =~ "GitHub username is required"
  end
end
