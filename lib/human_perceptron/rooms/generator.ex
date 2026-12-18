defmodule HumanPerceptron.Rooms.Generator do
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
      Req.new(System.get_env("Cloudflare AI Workers URL"))
      |> Req.post(
        json: %{
          messages: [
            %{
              role: "system",
              content: get_system_prompt(room.bots, room.stream_topic)
            },
            %{role: "user", content: get_input_prompt(room.messages)}
          ],
          model: System.get_env("Cloudflare AI Model Id"),
          chat_template_kwargs: %{
            enable_thinking: false
          },
          options: %{
            rejectIfBusy: true
          },
          stream: false,
          response_format: get_response_format(Enum.empty?(room.messages))
        },
        auth: {:bearer, System.get_env("Cloudflare AI Workers API Key")},
        receive_timeout: 120_000
      )

    {:ok, content} =
      IO.inspect(resp.body)
      |> Map.get("choices")
      |> Enum.at(0)
      |> Map.get("message")
      |> Map.get("content")
      |> JSON.decode()

    content
  end

  defp get_system_prompt(bots, stream_topic) do
    prompt = """
    This is a game, where the goal is to be a moderator of a fake stream.
    Some users will be LLMs and some will be real players.
    The goal is to eliminate the real players, they will have to pass for bots.
    Your task is to generate the messages for the bots in the room, at least 20.
    Also, separately, generate the stream content following the topic #{stream_topic}.
    I'll provide the latest state of the chat so you can adapt your messages.
    You can mention other users using @{user}.
    You can use the following emotes: [:heart:, :joy:, :frown:, :smile:, :cool:, :poop:]
    Unicode emojis are forbidden. Not mentioning with "@" is as well
    Your roles/users are:
    #{get_bots_description(bots)}
    """

    prompt
  end

  defp get_bots_description(bots) do
    Enum.reduce(bots, [], fn {name, personality}, acc -> ["#{name}: #{personality}" | acc] end)
    |> Enum.join("\n")
  end

  defp get_input_prompt([]) do
    prompt = "This is the start of the stream, no context yet"

    prompt
  end

  defp get_input_prompt(messages) do
    prompt = """
    The previous messages were:

    #{get_latest_messages(messages)}
    """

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

  defp get_response_format(include_title) do
    properties = %{
      messages: %{
        type: "array",
        items: %{
          type: "object",
          properties: %{
            user: %{type: "string"},
            message: %{type: "string"}
          },
          required: ["user", "message"]
        }
      },
      stream: %{
        type: "string"
      }
    }
    required = ["messages", "stream"]

    properties = if include_title, do: Map.put(properties, :stream_title, %{type: "string"}), else: properties
    required = if include_title, do: ["stream_title" | required], else: required

    %{
      type: "json_schema",
      json_schema: %{
        name: "user_messages",
        strict: true,
        schema: %{
          type: "object",
          properties: properties,
          required: required
        }
      }
    }
  end
end
