defmodule HumanPerceptronWeb.UserId do
  import Plug.Conn

  def init(opts), do: opts

  def call(conn, _opts) do
    conn = fetch_session(conn)
    if get_session(conn, :user_id) do
      conn
    else
      conn = fetch_cookies(conn, encrypted: ~w(user-id), max_age: 31_536_000)

      case conn.cookies["user-id"] do
        nil ->
          user_id = Ecto.UUID.generate()
          put_resp_cookie(conn, "user-id", user_id, encrypt: true)
          put_session(conn, :user_id, user_id)
        user_id -> put_session(conn, :user_id, user_id)
      end
  end
end
end
