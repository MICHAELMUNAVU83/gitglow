defmodule GitglowWeb.GitGlowLiveTest do
  use GitglowWeb.ConnCase

  import Phoenix.LiveViewTest

  test "renders the landing hero", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/")
    assert html =~ "Create a"
    assert html =~ "want to hire you."
    assert html =~ "GitGlow"
  end

  test "CTA advances to the input step", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    html =
      view
      |> element("button", "Build my README")
      |> render_click()

    assert html =~ "Set up your profile brief"
    assert html =~ "GitHub username or URL"
  end

  test "selecting a style highlights it", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    render_click(element(view, "button", "Build my README"))

    upload =
      file_input(view, "form", :cv, [
        %{
          name: "sample_cv.pdf",
          content: "fake cv content",
          type: "application/pdf"
        }
      ])

    _ = render_upload(upload, "sample_cv.pdf")

    html =
      view
      |> form("form", %{"github" => "octocat"})
      |> render_submit()

    assert html =~ "Personal website"

    html =
      view
      |> form("form", %{"website" => ""})
      |> render_submit()

    assert html =~ "Choose a README style"

    html = render_click(element(view, "button", "Hacker"))
    assert html =~ "Selected"
    assert html =~ "ring-accent"
  end

  test "submitting without a GitHub username shows an error", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    render_click(element(view, "button", "Build my README"))

    upload =
      file_input(view, "form", :cv, [
        %{
          name: "sample_cv.pdf",
          content: "fake cv content",
          type: "application/pdf"
        }
      ])

    _ = render_upload(upload, "sample_cv.pdf")

    html =
      view
      |> form("form", %{"github" => ""})
      |> render_submit()

    assert html =~ "GitHub username or URL is required"
  end
end
