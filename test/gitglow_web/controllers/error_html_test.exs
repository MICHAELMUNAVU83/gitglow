defmodule GitglowWeb.ErrorHTMLTest do
  use GitglowWeb.ConnCase, async: true

  # Bring render_to_string/4 for testing custom views
  import Phoenix.Template

  test "renders 404.html" do
    html = render_to_string(GitglowWeb.ErrorHTML, "404", "html", [])

    assert html =~ "This page never made it into the repo."
    assert html =~ "Back to GitGlow"
    assert html =~ "404"
  end

  test "renders 500.html" do
    html = render_to_string(GitglowWeb.ErrorHTML, "500", "html", [])

    assert html =~ "Something broke on our side."
    assert html =~ "Back to GitGlow"
    assert html =~ "500"
  end

  test "renders 422.html" do
    html = render_to_string(GitglowWeb.ErrorHTML, "422", "html", [])

    assert html =~ "We couldn&#39;t process that request."
    assert html =~ "422"
  end
end
