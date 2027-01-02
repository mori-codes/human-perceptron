defmodule HumanPerceptronWeb.Room.Index do
  import HumanPerceptronWeb.Room.Components
  use HumanPerceptronWeb, :live_view
  embed_templates "templates/*"
  alias HumanPerceptron.Rooms.{Bots, Manager}

  @impl true
  def mount(%{"id" => id}, %{"user_id" => user_id}, socket) do
    Phoenix.PubSub.subscribe(HumanPerceptron.PubSub, "room-update-#{id}")

    case get_room_by_id(id, connected?(socket)) do
      :not_found ->
        {:ok, socket |> redirect(to: ~p"/404")}

      room ->
        {:ok,
         socket
         |> put_private_user_id(user_id)
         |> assign_room_id(id)
         |> assign_room(room)
         |> assign_player_tag()
         |> assign_selected_user()
         |> assign_room_data()
        }
    end
  end

  defp put_private_user_id(socket, user_id) do
    socket |> put_private(:human_perceptron_user_id, user_id)
  end

  defp assign_room_id(socket, room_id) do
    socket
    |> assign(:room_id, room_id)
  end

  defp assign_room(%{private: %{human_perceptron_user_id: user_id}} = socket, room) do
    Bots.join_room(room, user_id)
    socket |> assign(:room, room)
  end

  defp assign_player_tag(
         %{assigns: %{room: room}, private: %{human_perceptron_user_id: user_id}} = socket
       ) do
    socket |> assign(:player_tag, Bots.get_player_from_user_id(room, user_id).player_name)
  end

  defp assign_room_data(socket) do
    socket
    |> assign_room_state()
    |> assign_reputation()
    |> assign_timer()
    |> assign_player_role()
    |> assign_players()
    |> assign_stream()
    |> assign_messages()
  end

  defp assign_room_state(%{assigns: %{room: room}} = socket) do
    socket |> assign(:room_state, Bots.get_room(room).state)
  end

  defp assign_reputation(%{assigns: %{room: room}} = socket) do
    socket |> assign(:reputation, Bots.get_room(room).hp)
  end

  defp assign_timer(%{assigns: %{room: room}} = socket) do
    socket |> assign(:timer, Bots.get_room(room).timer)
  end

  defp assign_players(%{assigns: %{room: room}} = socket) do
    socket |> assign(:players, Bots.get_players(room))
  end

  defp assign_stream(%{assigns: %{room: room}} = socket) do
    socket
    |> assign(:stream_title, Bots.get_room(room).stream_title)
    |> assign(:streaming, Bots.get_room(room).stream_buffer)
  end

  defp assign_messages(%{assigns: %{room: room}} = socket) do
    socket |> assign(:messages, Bots.get_room(room).messages)
  end

  defp assign_player_role(
         %{assigns: %{room: room}, private: %{human_perceptron_user_id: user_id}} = socket
       ) do
    socket |> assign(:player_role, Bots.get_player_role(room, user_id))
  end

  @impl true
  def handle_info(:new, socket) do
    {:noreply, socket |> assign_room_data()}
  end

  @impl true
  def handle_info({:timer, _value}, socket) do
    {:noreply, socket |> assign_timer()}
  end

  @impl true
  def handle_event("start_generation", _payload, %{assigns: %{room: room}} = socket) do
    Bots.generate_interactions(room)
    {:noreply, socket}
  end

  @impl true
  def handle_event("start_game", _payload, %{assigns: %{room: room}} = socket) do
    Bots.start_game(room)
    {:noreply, socket}
  end

  @impl true
  def handle_event("message_clicked", payload, %{assigns: %{room: room}} = socket) do

    {:noreply, assign_selected_user(socket, %{
      player: payload["player"],
      message_id: payload["id"],
      player_messages: Bots.get_player_messages(room, payload["player"])
    })}
  end

  @impl true
  def handle_event("clear_selected_player", _payload, socket) do
    {:noreply, assign_selected_user(socket)}
  end

  @impl true
  def render(%{room_state: room_state} = assigns) do
    case room_state do
      :waiting -> wait(assigns)
      :playing -> index(assigns)
      :done -> done(assigns)
    end
  end

  defp get_room_by_id(room_id, connected) do
    Manager.get_room(room_id, connected)
  end


  defp assign_selected_user(socket) do
    socket |> assign(:selected_user, nil)
  end

  defp assign_selected_user(socket, data) do
    socket |> assign(:selected_user, data)
  end
end
