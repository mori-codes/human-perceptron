defmodule HumanPerceptronWeb.JoinController do
  use HumanPerceptronWeb, :controller
  alias HumanPerceptron.Rooms.Manager

  def create(conn, _params) do
    room_id = room_id_generator()
    Manager.create_room(room_id, %{})
    redirect(conn, to: ~p"/room/#{room_id}")
  end

  def join(conn, _params) do
    room_id = conn.body_params["room-id"]

    # TODO: Fail condition
    case Manager.get_room(room_id, false) do
      nil -> redirect(conn, to: "/404")
      _ -> redirect(conn, to: ~p"/room/#{room_id}")
    end
  end

  defp room_id_generator() do
    values = "QWERTYUIOPASDFGHJKLZXCFBNM1234567890"
    Enum.reduce(0..6, "", fn _, acc -> Enum.random(String.split(values, "")) <> acc end)
  end
end
