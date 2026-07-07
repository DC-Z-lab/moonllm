// Tests for the enriched ChatResponse fields and accessors (offline).

///|
test "response parses object/created/system_fingerprint" {
  let wire =
    #|{"id":"c1","object":"chat.completion","created":1700000000,"model":"gpt-4o","system_fingerprint":"fp_abc","choices":[{"index":0,"message":{"role":"assistant","content":"hi"},"finish_reason":"stop"}]}
  let resp : ChatResponse = @json.from_json(@json.parse(wire))
  assert_eq(resp.object, "chat.completion")
  assert_eq(resp.created, 1700000000L)
  assert_true(resp.system_fingerprint == Some("fp_abc"))
}

///|
test "response accessors: first / finish_reason / total_tokens" {
  let wire =
    #|{"id":"c1","model":"m","choices":[{"index":0,"message":{"role":"assistant","content":"hi"},"finish_reason":"stop"}],"usage":{"prompt_tokens":3,"completion_tokens":2,"total_tokens":5}}
  let resp : ChatResponse = @json.from_json(@json.parse(wire))
  assert_true(resp.first() is Some(_))
  assert_true(resp.finish_reason() == Some("stop"))
  assert_eq(resp.total_tokens(), 5)
  assert_false(resp.has_tool_calls())
}

///|
test "response tool_calls accessor" {
  let wire =
    #|{"id":"c1","model":"m","choices":[{"index":0,"message":{"role":"assistant","content":"","tool_calls":[{"id":"t1","type":"function","function":{"name":"f","arguments":"{}"}}]},"finish_reason":"tool_calls"}]}
  let resp : ChatResponse = @json.from_json(@json.parse(wire))
  assert_true(resp.has_tool_calls())
  assert_eq(resp.tool_calls().length(), 1)
  assert_eq(resp.tool_calls()[0].id, "t1")
}

///|
test "choice truncated / wants_tools" {
  let wire =
    #|{"index":0,"message":{"role":"assistant","content":"x"},"finish_reason":"length"}
  let c : Choice = @json.from_json(@json.parse(wire))
  assert_true(c.truncated())
  assert_false(c.wants_tools())
}

///|
test "usage add and zero" {
  let a = Usage::{ prompt_tokens: 1, completion_tokens: 2, total_tokens: 3 }
  let b = Usage::{ prompt_tokens: 10, completion_tokens: 20, total_tokens: 30 }
  let sum = a.add(b)
  assert_eq(sum.total_tokens, 33)
  assert_eq(sum.prompt_tokens, 11)
  assert_eq(Usage::zero().total_tokens, 0)
}

///|
test "total_tokens is zero when usage absent" {
  let wire =
    #|{"id":"c1","model":"m","choices":[{"index":0,"message":{"role":"assistant","content":"hi"},"finish_reason":"stop"}]}
  let resp : ChatResponse = @json.from_json(@json.parse(wire))
  assert_eq(resp.total_tokens(), 0)
}
