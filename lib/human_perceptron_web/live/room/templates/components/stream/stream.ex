defmodule HumanPerceptronWeb.Room.Components.Stream do
  use Phoenix.LiveComponent

  def update(assigns, socket) do
    messages = assigns.streaming |> Enum.reverse()
    {:ok, socket |> assign(assigns) |> push_new_messages_event(messages)}
  end

  defp push_new_messages_event(socket, messages) do
    IO.inspect(messages)
    socket |> push_event("new_stream_content", %{messages: messages})
  end
end
