// Tests for legacy completions and image generation endpoints (offline).

///|
test "completion request serializes prompt and params" {
  let req = CompletionRequest::new("gpt-3.5-turbo-instruct", "Once upon a time")
    .max_tokens(64)
    .temperature(0.8)
    .stop(["\n\n"])
  let json = req.to_json().stringify()
  assert_true(json.contains("Once upon a time"))
  assert_true(json.contains("\"max_tokens\":64"))
  assert_true(json.contains("\"temperature\":0.8"))
  assert_true(json.contains("\"stop\":[\"\\n\\n\"]"))
}

///|
test "completion response decodes text" {
  let wire =
    #|{"id":"cmpl-1","model":"m","choices":[{"index":0,"text":" and they lived happily.","finish_reason":"stop"}],"usage":{"prompt_tokens":4,"completion_tokens":6,"total_tokens":10}}
  let resp : CompletionResponse = @json.from_json(@json.parse(wire))
  assert_eq(resp.text(), " and they lived happily.")
  assert_eq(resp.usage.unwrap().total_tokens, 10)
}

///|
test "image request serializes options" {
  let req = ImageRequest::new("a red bicycle")
    .model("gpt-image-1")
    .size("1024x1024")
    .n(2)
    .quality("high")
  let json = req.to_json().stringify()
  assert_true(json.contains("a red bicycle"))
  assert_true(json.contains("\"size\":\"1024x1024\""))
  assert_true(json.contains("\"n\":2"))
  assert_true(json.contains("gpt-image-1"))
}

///|
test "image response decodes urls" {
  let wire =
    #|{"created":1700000000,"data":[{"url":"https://img/1.png"},{"url":"https://img/2.png"}]}
  let resp : ImageResponse = @json.from_json(@json.parse(wire))
  assert_eq(resp.data.length(), 2)
  assert_true(resp.urls() == ["https://img/1.png", "https://img/2.png"])
}

///|
test "image response decodes b64 and revised prompt" {
  let wire =
    #|{"created":1,"data":[{"b64_json":"AAAA","revised_prompt":"a bright red bicycle"}]}
  let resp : ImageResponse = @json.from_json(@json.parse(wire))
  assert_true(resp.data[0].b64_json == Some("AAAA"))
  assert_true(resp.data[0].revised_prompt == Some("a bright red bicycle"))
  assert_eq(resp.urls().length(), 0)
}
