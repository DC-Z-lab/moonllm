// Tests for conversation management and token budgeting (offline).

///|
test "conversation builds messages with system prompt" {
  let conv = Conversation::new(system="You are helpful.")
  conv.user("hello")
  conv.assistant("hi there")
  conv.user("how are you?")
  let msgs = conv.to_messages()
  // system + 3 turns
  assert_eq(msgs.length(), 4)
  assert_true(msgs[0].role == System)
  assert_true(msgs[1].role == User)
  assert_true(msgs[2].role == Assistant)
}

///|
test "conversation to_request carries model and messages" {
  let conv = Conversation::new()
  conv.user("x")
  let req = conv.to_request("gpt-4o")
  assert_eq(req.model, "gpt-4o")
  assert_eq(req.messages.length(), 1)
}

///|
test "add_response appends assistant turn" {
  let conv = Conversation::new()
  conv.user("q")
  let wire =
    #|{"id":"1","model":"m","choices":[{"index":0,"message":{"role":"assistant","content":"answer"},"finish_reason":"stop"}]}
  let resp : ChatResponse = @json.from_json(@json.parse(wire))
  let text = conv.add_response(resp)
  assert_eq(text, "answer")
  assert_eq(conv.length(), 2)
}

///|
test "estimate_tokens approximates 4 chars per token" {
  assert_eq(estimate_tokens(""), 0)
  assert_eq(estimate_tokens("abcd"), 1)
  assert_eq(estimate_tokens("abcde"), 2)
  assert_eq(estimate_tokens("12345678"), 2)
}

///|
test "conversation estimate grows with content" {
  let conv = Conversation::new(system="sys")
  let base = conv.estimate_tokens()
  conv.user("a longer user message that has some words in it")
  assert_true(conv.estimate_tokens() > base)
}

///|
test "trim_to_budget drops oldest messages" {
  let conv = Conversation::new()
  // Add several sizeable messages.
  for i in 0..<10 {
    conv.user("this is a fairly long message number \{i} with padding text")
  }
  let before = conv.length()
  let dropped = conv.trim_to_budget(30)
  assert_true(dropped > 0)
  assert_eq(conv.length(), before - dropped)
  // Budget should now be respected (or only one message remains).
  assert_true(conv.estimate_tokens() <= 30 || conv.length() == 1)
}

///|
test "clear removes messages but keeps system" {
  let conv = Conversation::new(system="keep me")
  conv.user("x")
  conv.clear()
  assert_eq(conv.length(), 0)
  assert_eq(conv.to_messages().length(), 1)
  assert_true(conv.to_messages()[0].role == System)
}

///|
test "set_system replaces prompt" {
  let conv = Conversation::new()
  conv.set_system("new prompt")
  assert_true(conv.to_messages()[0].role == System)
}
