// Blackbox tests against the public API. Run with `moon test --target native`.

///|
test "sse line: data field with space" {
  let r = parse_sse_line("data: {\"a\":1}\n")
  assert_true(r == Some(("data", "{\"a\":1}")))
}

///|
test "sse line: comment and blank ignored" {
  assert_true(parse_sse_line(": keep-alive\n") is None)
  assert_true(parse_sse_line("\n") is None)
  assert_true(parse_sse_line("\r\n") is None)
}

///|
test "sse line: field without value" {
  assert_true(parse_sse_line("event\n") == Some(("event", "")))
}

///|
test "stream data: content delta" {
  let chunk = parse_stream_data(
    "{\"choices\":[{\"delta\":{\"content\":\"Hello\"},\"index\":0}]}",
  )
  assert_true(chunk.unwrap().content == Some("Hello"))
  assert_true(chunk.unwrap().finish_reason == None)
}

///|
test "stream data: role-only chunk yields None" {
  let chunk = parse_stream_data(
    "{\"choices\":[{\"delta\":{\"role\":\"assistant\"},\"index\":0}]}",
  )
  assert_true(chunk is None)
}

///|
test "stream data: finish_reason chunk" {
  let chunk = parse_stream_data(
    "{\"choices\":[{\"delta\":{},\"finish_reason\":\"stop\",\"index\":0}]}",
  )
  assert_true(chunk.unwrap().content == None)
  assert_true(chunk.unwrap().finish_reason == Some("stop"))
}

///|
test "chat request serializes required fields" {
  let req = ChatRequest::new("gpt-4o", [Message::user("hi")])
    .temperature(0.5)
    .max_tokens(128)
  let json = req.to_json().stringify()
  // Model, message, and options must all be present.
  assert_true(json.contains("gpt-4o"))
  assert_true(json.contains("\"role\":\"user\""))
  assert_true(json.contains("\"content\":\"hi\""))
  assert_true(json.contains("\"max_tokens\":128"))
  assert_true(json.contains("\"stream\":false"))
}

///|
test "multimodal message serializes content parts" {
  let msg = Message::user_parts([
    ContentPart::text("what is this?"),
    ContentPart::image_url("https://example.com/cat.png"),
  ])
  let json = msg.to_json().stringify()
  assert_true(json.contains("\"type\":\"text\""))
  assert_true(json.contains("\"type\":\"image_url\""))
  assert_true(json.contains("https://example.com/cat.png"))
}

///|
test "image_base64 wraps as data uri" {
  let part = ContentPart::image_base64("image/png", "AAAA")
  let msg = Message::user_parts([part])
  let json = msg.to_json().stringify()
  assert_true(json.contains("data:image/png;base64,AAAA"))
}

///|
test "chat response decodes from wire json" {
  let wire =
    #|{"id":"cmpl-1","model":"gpt-4o","choices":[{"index":0,"message":{"role":"assistant","content":"Hi there"},"finish_reason":"stop"}],"usage":{"prompt_tokens":10,"completion_tokens":3,"total_tokens":13}}
  let json = @json.parse(wire)
  let resp : ChatResponse = @json.from_json(json)
  assert_eq(resp.id, "cmpl-1")
  assert_eq(resp.text(), "Hi there")
  assert_eq(resp.usage.unwrap().total_tokens, 13)
}

///|
test "tool call round-trips through json" {
  let wire =
    #|{"id":"call_1","type":"function","function":{"name":"get_weather","arguments":"{\"city\":\"SF\"}"}}
  let json = @json.parse(wire)
  let tc : ToolCall = @json.from_json(json)
  assert_eq(tc.id, "call_1")
  assert_eq(tc.function.name, "get_weather")
}
