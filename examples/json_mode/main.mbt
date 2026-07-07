///|
/// JSON-mode example: ask the model to extract structured fields and return a
/// JSON object, then parse it back into typed MoonBit values.
///
/// Environment:
///   MOONLLM_API_KEY   required
///   MOONLLM_BASE_URL  OpenAI-compatible base URL
///   MOONLLM_MODEL     model supporting JSON mode (default: gpt-4o-mini)
///
///   moon run examples/json_mode --target native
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
  let request = @llm.ChatRequest::new(model, [
      @llm.Message::system(
        "Extract the person's name and age. Reply with a JSON object with keys \"name\" (string) and \"age\" (number).",
      ),
      @llm.Message::user("Hi, I'm Alice and I just turned 30 last week."),
    ])
    .json_mode()
    .max_tokens(100)
  let resp = client.chat(request)
  let text = resp.text()
  println("raw JSON: \{text}")

  // Parse the returned JSON object.
  let json = @json.parse(text) catch {
    _ => {
      println("(could not parse as JSON)")
      return
    }
  }
  match json {
    Object(obj) => {
      let name = match obj.get("name") {
        Some(String(s)) => s
        _ => "?"
      }
      let age = match obj.get("age") {
        Some(Number(n, ..)) => n.to_int()
        _ => -1
      }
      println("parsed -> name=\{name}, age=\{age}")
    }
    _ => println("(expected a JSON object)")
  }
}
