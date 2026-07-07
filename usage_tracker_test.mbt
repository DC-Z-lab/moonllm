// Tests for UsageTracker and the logging observer (offline).

///|
test "usage tracker accumulates" {
  let t = UsageTracker::new()
  t.record({ prompt_tokens: 10, completion_tokens: 5, total_tokens: 15 })
  t.record({ prompt_tokens: 20, completion_tokens: 10, total_tokens: 30 })
  assert_eq(t.calls(), 2)
  assert_eq(t.total_tokens(), 45)
  assert_eq(t.snapshot().prompt_tokens, 30)
}

///|
test "usage tracker record_response with usage" {
  let t = UsageTracker::new()
  let wire =
    #|{"id":"1","model":"m","choices":[{"index":0,"message":{"role":"assistant","content":"x"},"finish_reason":"stop"}],"usage":{"prompt_tokens":4,"completion_tokens":2,"total_tokens":6}}
  let resp : ChatResponse = @json.from_json(@json.parse(wire))
  t.record_response(resp)
  assert_eq(t.calls(), 1)
  assert_eq(t.total_tokens(), 6)
}

///|
test "usage tracker record_response without usage counts call only" {
  let t = UsageTracker::new()
  let wire =
    #|{"id":"1","model":"m","choices":[{"index":0,"message":{"role":"assistant","content":"x"},"finish_reason":"stop"}]}
  let resp : ChatResponse = @json.from_json(@json.parse(wire))
  t.record_response(resp)
  assert_eq(t.calls(), 1)
  assert_eq(t.total_tokens(), 0)
}

///|
test "usage tracker cost" {
  let t = UsageTracker::new(
    prompt_price_per_1k=0.01,
    completion_price_per_1k=0.03,
  )
  t.record({ prompt_tokens: 1000, completion_tokens: 1000, total_tokens: 2000 })
  // 0.01 + 0.03 = 0.04
  assert_true((t.cost() - 0.04).abs() < 1.0e-9)
}

///|
test "usage tracker reset" {
  let t = UsageTracker::new()
  t.record({ prompt_tokens: 5, completion_tokens: 5, total_tokens: 10 })
  t.reset()
  assert_eq(t.calls(), 0)
  assert_eq(t.total_tokens(), 0)
}

///|
test "log level ranks order" {
  assert_true(LogLevel::Debug.rank() < LogLevel::Info.rank())
  assert_true(LogLevel::Info.rank() < LogLevel::Warn.rank())
  assert_true(LogLevel::Warn.rank() < LogLevel::Error.rank())
}

///|
test "memory logger respects min level" {
  let logger = MemoryLogger::new(min_level=Warn)
  logger.log(Info, "ignored")
  logger.log(Warn, "kept")
  logger.log(Error, "also kept")
  assert_eq(logger.count(), 2)
  assert_true(logger.has_at_least(Error))
}

///|
test "memory logger logs requests" {
  let logger = MemoryLogger::new(min_level=Info)
  logger.log_request({
    path: "/chat/completions",
    request_body: "{}",
    status: 200,
    response_body: "{\"ok\":1}",
    ok: true,
  })
  logger.log_request({
    path: "/chat/completions",
    request_body: "{}",
    status: 500,
    response_body: "err",
    ok: false,
  })
  assert_eq(logger.count(), 2)
  assert_true(logger.has_at_least(Error))
  assert_true(logger.dump().contains("/chat/completions"))
}
