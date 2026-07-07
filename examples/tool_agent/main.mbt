///|
/// Tool-calling example: advertise a `get_weather` tool built with the typed
/// `Schema` builder, let the model request it, "execute" it locally, then feed
/// the result back for a final answer.
///
/// Environment:
///   MOONLLM_API_KEY   required
///   MOONLLM_BASE_URL  OpenAI-compatible base URL
///   MOONLLM_MODEL     a tool-capable model (default: gpt-4o-mini)
///
///   moon run examples/tool_agent --target native
async fn main {
  let key = @env.get_env_var("MOONLLM_API_KEY").unwrap_or("")
  guard key != "" else {
    println("error: set MOONLLM_API_KEY")
    return
  }
  let base_url = @env.get_env_var("MOONLLM_BASE_URL").unwrap_or(
    "https://api.openai.com/v1",
  )
  let model = @env.get_env_var("MOONLLM_MODEL").unwrap_or("gpt-4o-mini")
  let client = @llm.Client::new(key, base_url~)

  // Define the tool with a type-safe JSON Schema.
  let weather_tool = @llm.Tool::with_schema(
    "get_weather",
    "Get the current temperature for a city, in Celsius.",
    @llm.Schema::object(
      fields=[("city", @llm.Schema::string(description="The city name"))],
      required=["city"],
    ),
  )
  let conv = @llm.Conversation::new(
    system="You are a weather assistant. Use tools when needed.",
  )
  conv.user("What's the weather in Paris?")

  // First round: the model should ask to call the tool.
  let request = conv.to_request(model).tools([weather_tool]).max_tokens(300)
  let resp = client.chat(request)
  guard resp.choices.get(0) is Some(choice) else {
    println("no choice returned")
    return
  }
  match choice.message.tool_calls {
    Some(calls) => {
      println("model requested \{calls.length()} tool call(s):")
      // Append the assistant's tool-call message to history.
      conv.push(choice.message)
      for call in calls {
        println("  -> \{call.function.name}(\{call.function.arguments})")
        // "Execute" the tool. A real app would parse arguments and look up
        // live data; here we return a canned result.
        let result = "{\"temperature\": 18, \"unit\": \"celsius\"}"
        conv.tool_result(call.id, result)
      }
      // Second round: feed results back for a natural-language answer.
      let followup = conv.to_request(model).max_tokens(300)
      let final_resp = client.chat(followup)
      println("\nfinal answer: \{final_resp.text()}")
    }
    None =>
      println("model answered directly: \{choice.message.content.to_text()}")
  }
}
