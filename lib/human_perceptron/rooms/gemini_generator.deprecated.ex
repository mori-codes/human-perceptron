defmodule HumanPerceptron.Rooms.GeminiGeneratorDeprecated do
  alias HumanPerceptron.Rooms.State

  @spec generate_interactions(room :: %State{}) :: tuple()
  def generate_interactions(room) do
    caller = self()

    Task.start(fn ->
      data = llm_request(room)
      send(caller, {:new_batch, data})
    end)
  end

  defp llm_request(room) do
    {:ok, resp} =
      Req.new(System.get_env("Gemini URL"))
      |> Req.Request.put_header("x-goog-api-key", System.get_env("Gemini API Key"))
      |> Req.Request.put_header("Content-Type", "application/json")
      |> Req.Request.put_header("Api-Revision", "2026-05-20")
      |> Req.post(
        json: %{
          model: System.get_env("Gemini Model Id"),
          system_instruction: get_system_prompt(room.bots),
          generation_config: %{
            thinking_level: "minimal"
          },
          input: get_input_prompt(room.messages),
          response_format: get_response_format()
        }
      )

    IO.inspect(resp)
    resp.body
  end

  defp get_system_prompt(bots) do
    prompt = """
    This is a game, where the goal is to be a moderator of a fake stream.
    Some users will be LLMs and some will be real players.
    The goal is to eliminate the real players, they will have to pass for bots.
    Your task is to generate the messages for the bots in the room.
    I'll provide the latest state of the chat so you can adapt your messages.
    You can mention other users using @{user}.
    You can use the following emotes: [:heart:, :joy:, :frown:, :smile:, :cool:, :poop:]
    Your roles/users are:
    #{get_bots_description(bots)}
    """

    IO.inspect("System Prompt Generated: #{prompt}")
  end

  defp get_bots_description(bots) do
    Enum.reduce(bots, [], fn {name, personality}, acc -> ["#{name}: #{personality}" | acc] end)
    |> Enum.join("\n")
  end

  defp get_input_prompt([]) do
    prompt = "This is the start of the stream, no context yet"

    IO.inspect("Prompt Input Generated: #{prompt}")
    prompt
  end

  defp get_input_prompt(messages) do
    prompt = """
    The previous messages were:

    #{get_latest_messages(messages)}
    """

    IO.inspect("Prompt Input Generated: #{prompt}")
    prompt
  end

  defp get_latest_messages(messages) do
    Enum.slice(messages, 0..20)
    |> Enum.reduce([], fn {player, message}, acc ->
      ["#{player}: #{message}" | acc]
    end)
    |> Enum.reverse()
    |> Enum.join("\n")
  end

  defp get_response_format() do
    %{
      type: "text",
      mime_type: "application/json",
      schema: %{
        type: "object",
        properties: %{
          messages: %{
            type: "array",
            items: %{
              type: "object",
              properties: %{
                user: %{type: "string"},
                message: %{type: "string"}
              }
            }
          }
        }
      }
    }
  end
end
