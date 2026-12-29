defmodule HumanPerceptronWeb.Room.Components.Chatbox do
  use HumanPerceptronWeb, :live_component
  alias HumanPerceptron.Rooms.Bots

  @impl true
  def update(assigns, socket) do
    {:ok, assign(socket, assigns) |> assign_chat_form()}
  end

  defp assign_chat_form(socket) do
    socket |> assign(:chat_form, to_form(%{"chat-message" => ""}, as: :user))
  end

  defp assign_chat_form(socket, msg) do
    socket |> assign(:chat_form, to_form(%{"chat-message" => msg}, as: :user))
  end

  @impl true
  def handle_event(
        "chat_submit",
        %{"chat-message" => chat_message},
        %{assigns: %{room: room, player_tag: player_tag}} = socket
      ) do
    Bots.submit_message(room, player_tag, chat_message)
    {:noreply, socket |> assign_chat_form()}
  end

  @impl true
  def handle_event("message_update", %{"chat-message" => chat_message}, socket) do
    # TODO: This doesn't avoid extreme typing, attack from JS world
    {:noreply, socket |> assign_chat_form(String.slice(chat_message, 0..300))}
  end
end
