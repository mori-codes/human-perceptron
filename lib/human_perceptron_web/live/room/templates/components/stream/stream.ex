defmodule HumanPerceptronWeb.Room.Components.Stream do
  use HumanPerceptronWeb, :live_component

  def update(assigns, socket) do
    messages = assigns.streaming |> Enum.reverse()
    {:ok, socket |> assign(assigns) |> push_new_messages_event(messages)}
  end

  defp push_new_messages_event(socket, messages) do
    socket |> push_event("new_stream_content", %{messages: messages})
  end
end
