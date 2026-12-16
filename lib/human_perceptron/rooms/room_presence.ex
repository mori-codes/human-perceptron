# This checks the current users connected to a specific room
# Each room should have a room presence
# If no live_views are connected while the room is running
# It should get destroyed

defmodule HumanPerceptron.Rooms.RoomPresence do
  use GenServer
  alias HumanPerceptron.Rooms.Manager

  @time_to_deletion 5000

  def start_link({room_id}) do
    GenServer.start_link(__MODULE__, room_id, [])
  end

  def player_joined(presence, id) do
    GenServer.cast(presence, {:player_joined, id})
  end

  @impl true
  def init(room_id) do
    {:ok, %{room_id: room_id, players: MapSet.new()}}
  end

  @impl true
  def handle_cast({:player_joined, pid}, state) do
    Process.monitor(pid)

    IO.puts("Player joined, num of players: #{Map.get(state, :players) |> MapSet.size() |> Kernel.+(1)}")
    {:noreply, Map.update!(state, :players, fn players -> MapSet.put(players, pid) end)}
  end

  @impl true
  def handle_info(:empty_room, %{players: players, room_id: room_id} = state) do
    if Enum.empty?(players) do
      IO.puts("Closing room #{room_id} for good: #{MapSet.to_list(players)}")
      Manager.delete_room(room_id)
      {:stop, :normal, state}
    else
      {:noreply, state}
    end
  end

  @impl true
  def handle_info({:DOWN, _ref, :process, pid, _reason}, state) do
    players_left = Map.get(state, :players) |> MapSet.delete(pid)

    IO.puts("Player left, num of players: #{players_left |> MapSet.size()}")
    if Enum.empty?(players_left) do
      Process.send_after(self(), :empty_room, @time_to_deletion)
    end

    {:noreply, Map.put(state, :players, players_left)}
  end
end
