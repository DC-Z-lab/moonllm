// Tests for the SSE framer and streaming tool-call accumulation (offline).

///|
test "sse parser: single data line emits on blank line" {
  let p = SSEParser::new()
  assert_true(p.push_line("data: hello\n") is None)
  let ev = p.push_line("\n").unwrap()
  assert_eq(ev.data, "hello")
  assert_true(ev.event == None)
}

///|
test "sse parser: multi-line data concatenated with newline" {
  let p = SSEParser::new()
  ignore(p.push_line("data: line1\n"))
  ignore(p.push_line("data: line2\n"))
  let ev = p.push_line("\n").unwrap()
  assert_eq(ev.data, "line1\nline2")
}

///|
test "sse parser: event and id fields captured" {
  let p = SSEParser::new()
  ignore(p.push_line("event: message\n"))
  ignore(p.push_line("id: 42\n"))
  ignore(p.push_line("data: x\n"))
  let ev = p.push_line("\n").unwrap()
  assert_true(ev.event == Some("message"))
  assert_true(ev.id == Some("42"))
  assert_eq(ev.data, "x")
}

///|
test "sse parser: comment lines ignored" {
  let p = SSEParser::new()
  assert_true(p.push_line(": keep-alive\n") is None)
  ignore(p.push_line("data: y\n"))
  let ev = p.push_line("\n").unwrap()
  assert_eq(ev.data, "y")
}

///|
test "sse parser: retry field parsed as int" {
  let p = SSEParser::new()
  ignore(p.push_line("retry: 3000\n"))
  ignore(p.push_line("data: z\n"))
  let ev = p.push_line("\n").unwrap()
  assert_true(ev.retry == Some(3000))
}

///|
test "sse parser: stray blank lines produce no event" {
  let p = SSEParser::new()
  assert_true(p.push_line("\n") is None)
  assert_true(p.push_line("\r\n") is None)
}

///|
test "stream data: tool_call delta parsed" {
  let chunk = parse_stream_data(
    (
      #|{"choices":[{"delta":{"tool_calls":[{"index":0,"id":"call_1","function":{"name":"get_weather","arguments":"{\"ci"}}]},"index":0}]}
    ),
  ).unwrap()
  assert_eq(chunk.tool_calls.length(), 1)
  assert_true(chunk.tool_calls[0].id == Some("call_1"))
  assert_true(chunk.tool_calls[0].name == Some("get_weather"))
  assert_true(chunk.tool_calls[0].arguments == Some("{\"ci"))
}

///|
test "tool call accumulator assembles fragments across chunks" {
  let acc = ToolCallAccumulator::new()
  acc.add([
    {
      index: 0,
      id: Some("call_1"),
      name: Some("get_weather"),
      arguments: Some("{\"city\":"),
    },
  ])
  acc.add([{ index: 0, id: None, name: None, arguments: Some("\"SF\"}") }])
  let calls = acc.finish()
  assert_eq(calls.length(), 1)
  assert_eq(calls[0].id, "call_1")
  assert_eq(calls[0].function.name, "get_weather")
  assert_eq(calls[0].function.arguments, "{\"city\":\"SF\"}")
}

///|
test "tool call accumulator handles two parallel calls" {
  let acc = ToolCallAccumulator::new()
  acc.add([{ index: 0, id: Some("a"), name: Some("f"), arguments: Some("1") }])
  acc.add([{ index: 1, id: Some("b"), name: Some("g"), arguments: Some("2") }])
  acc.add([{ index: 0, id: None, name: None, arguments: Some("0") }])
  let calls = acc.finish()
  assert_eq(calls.length(), 2)
  assert_eq(calls[0].function.arguments, "10")
  assert_eq(calls[1].function.arguments, "2")
}
