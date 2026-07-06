///|
/// Demo: chat completion (non-streaming + streaming) via the moonllm library.
///
/// Configure via environment variables before running:
///   MOONLLM_API_KEY   your API key (required)
///   MOONLLM_BASE_URL  OpenAI-compatible base URL (default: OpenAI public API)
///   MOONLLM_MODEL     model id (default: gpt-4o-mini)
///
///   moon run cmd/main --target native
async fn main {
  let key = @env.get_env_var("MOONLLM_API_KEY").unwrap_or("")
  guard key != "" else {
    println(
      "error: set MOONLLM_API_KEY (and optionally MOONLLM_BASE_URL / MOONLLM_MODEL)",
    )
    return
  }
  let base_url = @env.get_env_var("MOONLLM_BASE_URL").unwrap_or(
    "https://api.openai.com/v1",
  )
  let model = @env.get_env_var("MOONLLM_MODEL").unwrap_or("gpt-4o-mini")
  let client = @lib.Client::new(key, base_url~)

  // --- non-streaming ---
  let request = @lib.ChatRequest::new(model, [
    @lib.Message::system("You are a terse assistant."),
    @lib.Message::user("Say hi in exactly 3 words."),
  ]).max_tokens(50)
  let resp = client.chat(request)
  println("reply: \{resp.text()}")
  if resp.usage is Some(u) {
    println(
      "tokens: prompt=\{u.prompt_tokens} completion=\{u.completion_tokens}",
    )
  }

  // --- streaming ---
  println("\n--- streaming ---")
  let stream_req = @lib.ChatRequest::new(model, [
    @lib.Message::user("Count from 1 to 5, one number per line."),
  ]).max_tokens(100)
  let full = client.chat_stream(stream_req, fn(delta) { println(delta) })
  println("--- accumulated \{full.length()} chars ---")
}
