// Tests for the Gemini generateContent adapter (offline).

///|
test "gemini request maps roles and system instruction" {
  let req = ChatRequest::new("gemini-1.5-pro", [
    Message::system("Be concise."),
    Message::user("Hello"),
    Message::assistant("Hi"),
  ]).temperature(0.4)
  let json = gemini_request_body(req).stringify()
  assert_true(json.contains("\"systemInstruction\""))
  assert_true(json.contains("Be concise."))
  // user stays user, assistant becomes model
  assert_true(json.contains("\"role\":\"user\""))
  assert_true(json.contains("\"role\":\"model\""))
  assert_true(json.contains("\"temperature\":0.4"))
}

///|
test "gemini request maps max_tokens to maxOutputTokens" {
  let req = ChatRequest::new("g", [Message::user("x")]).max_tokens(512)
  let json = gemini_request_body(req).stringify()
  assert_true(json.contains("\"maxOutputTokens\":512"))
}

///|
test "gemini request wraps text parts" {
  let req = ChatRequest::new("g", [Message::user("hello")])
  let json = gemini_request_body(req).stringify()
  assert_true(json.contains("\"parts\""))
  assert_true(json.contains("\"text\":\"hello\""))
}

///|
test "gemini response parses text and usage" {
  let wire =
    #|{"candidates":[{"content":{"parts":[{"text":"Hello "},{"text":"there"}],"role":"model"},"finishReason":"STOP"}],"usageMetadata":{"promptTokenCount":8,"candidatesTokenCount":3,"totalTokenCount":11}}
  let resp = parse_gemini_response(@json.parse(wire))
  assert_eq(resp.text(), "Hello there")
  assert_true(resp.finish_reason() == Some("stop"))
  assert_eq(resp.total_tokens(), 11)
}

///|
test "gemini finish reason mapping for max tokens" {
  let wire =
    #|{"candidates":[{"content":{"parts":[{"text":"x"}]},"finishReason":"MAX_TOKENS"}]}
  let resp = parse_gemini_response(@json.parse(wire))
  assert_true(resp.finish_reason() == Some("length"))
}

///|
test "gemini empty candidates yields empty text" {
  let resp = parse_gemini_response(@json.parse("{\"candidates\":[]}"))
  assert_eq(resp.text(), "")
}
