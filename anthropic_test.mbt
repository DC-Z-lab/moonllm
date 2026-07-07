// Tests for the Anthropic Messages API adapter (offline).

///|
test "anthropic request hoists system prompt" {
  let req = ChatRequest::new("claude-3-5-sonnet", [
    Message::system("You are helpful."),
    Message::user("hi"),
  ]).max_tokens(256)
  let json = anthropic_request_body(req).stringify()
  assert_true(json.contains("\"system\":\"You are helpful.\""))
  assert_true(json.contains("\"max_tokens\":256"))
  // The system message must NOT appear in the messages array.
  assert_true(json.contains("\"role\":\"user\""))
  assert_false(json.contains("\"role\":\"system\""))
}

///|
test "anthropic request defaults max_tokens when unset" {
  let req = ChatRequest::new("claude", [Message::user("hi")])
  let json = anthropic_request_body(req).stringify()
  assert_true(json.contains("\"max_tokens\":1024"))
}

///|
test "anthropic request merges multiple system messages" {
  let req = ChatRequest::new("claude", [
    Message::system("A."),
    Message::system("B."),
    Message::user("hi"),
  ])
  let json = anthropic_request_body(req).stringify()
  assert_true(json.contains("A.\\n\\nB."))
}

///|
test "anthropic request maps stop to stop_sequences" {
  let req = ChatRequest::new("claude", [Message::user("hi")]).stop(["END"])
  let json = anthropic_request_body(req).stringify()
  assert_true(json.contains("\"stop_sequences\":[\"END\"]"))
}

///|
test "anthropic response parses text blocks and usage" {
  let wire =
    #|{"id":"msg_1","model":"claude-3-5-sonnet","content":[{"type":"text","text":"Hello "},{"type":"text","text":"world"}],"stop_reason":"end_turn","usage":{"input_tokens":10,"output_tokens":5}}
  let resp = parse_anthropic_response(@json.parse(wire))
  assert_eq(resp.id, "msg_1")
  assert_eq(resp.text(), "Hello world")
  assert_true(resp.choices[0].finish_reason == Some("stop"))
  assert_eq(resp.usage.unwrap().total_tokens, 15)
}

///|
test "anthropic stop_reason mapping" {
  let wire =
    #|{"id":"m","model":"c","content":[{"type":"text","text":"x"}],"stop_reason":"max_tokens","usage":{"input_tokens":1,"output_tokens":1}}
  let resp = parse_anthropic_response(@json.parse(wire))
  assert_true(resp.choices[0].finish_reason == Some("length"))
}

///|
test "anthropic multimodal content converts to image block" {
  let msg = Message::user_parts([
    ContentPart::text("what is this"),
    ContentPart::image_url("https://example.com/x.png"),
  ])
  let req = ChatRequest::new("claude", [msg])
  let json = anthropic_request_body(req).stringify()
  assert_true(json.contains("\"type\":\"image\""))
  assert_true(json.contains("https://example.com/x.png"))
}
