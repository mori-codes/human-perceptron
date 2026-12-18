defmodule HumanPerceptronWeb.PageController do
  use HumanPerceptronWeb, :controller

  def home(conn, _params) do
    # The home page is often custom made,
    # so skip the default app layout.
    render(conn, :home)
  end

  def not_found(conn, _params) do
    render(conn, :not_found)
  end
end
