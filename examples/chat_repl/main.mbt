///|
/// Streaming multi-turn example: runs a short scripted conversation, streaming
/// each assistant reply token-by-token and keeping history across turns via
/// `Conversation`.
///
/// (A true interactive REPL needs line input from stdin; to keep the example
/// self-contained and runnable in CI-like environments, the user turns are
/// scripted here.)
///
/// Environment:
///   MOONLLM_API_KEY   required
///   MOONLLM_BASE_URL  OpenAI-compatible base URL
///   MOONLLM_MODEL     model id (default: gpt-4o-mini)
///
///   moon run examples/chat_repl --target native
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
  let conv = @llm.Conversation::new(
    system="You are a concise assistant. Keep replies to one sentence.",
  )
  let turns = [
    "Name a primary color.", "Now name another one.", "What do you get if you mix them?",
  ]
  for turn in turns {
    conv.user(turn)
    println("\nuser> \{turn}")
    let request = conv.to_request(model).max_tokens(100)
    let mut fragments = 0
    println("assistant> (streaming...)")
    let full = client.chat_stream(request, fn(delta) {
      // Each fragment as it arrives; a real UI would append without a newline.
      fragments = fragments + 1
      println("  | \{delta}")
    })
    println("assistant> \{full}  (\{fragments} fragment(s))")
    // Persist the assistant turn so the model has context next round.
    conv.assistant(full)
    // Keep the running history within a rough token budget.
    let dropped = conv.trim_to_budget(2000)
    if dropped > 0 {
      println("(trimmed \{dropped} old message(s) to fit budget)")
    }
  }
}
