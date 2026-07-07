///|
/// Vision example: send an image URL plus a question to a multimodal model.
///
/// Environment:
///   MOONLLM_API_KEY    required
///   MOONLLM_BASE_URL   OpenAI-compatible base URL
///   MOONLLM_MODEL      a vision-capable model (default: gpt-4o-mini)
///   MOONLLM_IMAGE_URL  the image to describe (has a sensible default)
///
///   moon run examples/vision --target native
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
  let image = @env.get_env_var("MOONLLM_IMAGE_URL").unwrap_or(
    "https://upload.wikimedia.org/wikipedia/commons/thumb/3/3a/Cat03.jpg/240px-Cat03.jpg",
  )
  let client = @llm.Client::new(key, base_url~)
  let msg = @llm.Message::user_parts([
    @llm.ContentPart::text("Describe this image in one sentence."),
    @llm.ContentPart::image_url(image),
  ])
  let request = @llm.ChatRequest::new(model, [msg]).max_tokens(200)
  let resp = client.chat(request)
  println("description: \{resp.text()}")
}
