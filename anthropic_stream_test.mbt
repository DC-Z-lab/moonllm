// Tests for Anthropic streaming event parsing and tool_use blocks (offline).

///|
test "anthropic text_delta becomes content chunk" {
  let chunk = parse_anthropic_event(
    "content_block_delta",
    (
      #|{"index":0,"delta":{"type":"text_delta","text":"Hello"}}
    ),
  ).unwrap()
  assert_true(chunk.content == Some("Hello"))
}

///|
test "anthropic input_json_delta becomes tool_call fragment" {
  let chunk = parse_anthropic_event(
    "content_block_delta",
    (
      #|{"index":1,"delta":{"type":"input_json_delta","partial_json":"{\"c"}}
    ),
  ).unwrap()
  assert_eq(chunk.tool_calls.length(), 1)
  assert_eq(chunk.tool_calls[0].index, 1)
  assert_true(chunk.tool_calls[0].arguments == Some("{\"c"))
}

///|
test "anthropic content_block_start tool_use carries id and name" {
  let chunk = parse_anthropic_event(
    "content_block_start",
    (
      #|{"index":0,"content_block":{"type":"tool_use","id":"toolu_1","name":"get_weather"}}
    ),
  ).unwrap()
  assert_true(chunk.tool_calls[0].id == Some("toolu_1"))
  assert_true(chunk.tool_calls[0].name == Some("get_weather"))
}

///|
test "anthropic content_block_start text is ignored" {
  let chunk = parse_anthropic_event(
    "content_block_start",
    (
      #|{"index":0,"content_block":{"type":"text","text":""}}
    ),
  )
  assert_true(chunk is None)
}

///|
test "anthropic message_delta carries stop_reason" {
  let chunk = parse_anthropic_event(
    "message_delta",
    (
      #|{"delta":{"stop_reason":"end_turn"},"usage":{"output_tokens":10}}
    ),
  ).unwrap()
  assert_true(chunk.finish_reason == Some("stop"))
}

///|
test "anthropic ping event yields None" {
  let chunk = parse_anthropic_event("ping", "{}")
  assert_true(chunk is None)
}

///|
test "anthropic streamed tool call reassembles via accumulator" {
  let acc = ToolCallAccumulator::new()
  // start block
  let c1 = parse_anthropic_event(
    "content_block_start",
    (
      #|{"index":0,"content_block":{"type":"tool_use","id":"toolu_1","name":"f"}}
    ),
  ).unwrap()
  acc.add(c1.tool_calls)
  // argument fragments
  let c2 = parse_anthropic_event(
    "content_block_delta",
    (
      #|{"index":0,"delta":{"type":"input_json_delta","partial_json":"{\"x\":"}}
    ),
  ).unwrap()
  acc.add(c2.tool_calls)
  let c3 = parse_anthropic_event(
    "content_block_delta",
    (
      #|{"index":0,"delta":{"type":"input_json_delta","partial_json":"1}"}}
    ),
  ).unwrap()
  acc.add(c3.tool_calls)
  let calls = acc.finish()
  assert_eq(calls.length(), 1)
  assert_eq(calls[0].id, "toolu_1")
  assert_eq(calls[0].function.name, "f")
  assert_eq(calls[0].function.arguments, "{\"x\":1}")
}

///|
test "parse_anthropic_tool_calls from full response" {
  let wire =
    #|{"content":[{"type":"text","text":"Let me check."},{"type":"tool_use","id":"toolu_9","name":"get_weather","input":{"city":"SF"}}]}
  let calls = parse_anthropic_tool_calls(@json.parse(wire))
  assert_eq(calls.length(), 1)
  assert_eq(calls[0].id, "toolu_9")
  assert_eq(calls[0].function.name, "get_weather")
  assert_true(calls[0].function.arguments.contains("SF"))
}
