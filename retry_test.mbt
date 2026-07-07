// Tests for retry policy and backoff computation (offline).

///|
test "constant backoff is flat" {
  let p = RetryPolicy::new(3, Constant(delay_ms=200))
  assert_eq(p.delay_for(0), 200)
  assert_eq(p.delay_for(1), 200)
  assert_eq(p.delay_for(5), 200)
}

///|
test "exponential backoff doubles and caps" {
  let p = RetryPolicy::new(5, Exponential(base_ms=100, max_ms=1000))
  assert_eq(p.delay_for(0), 100)
  assert_eq(p.delay_for(1), 200)
  assert_eq(p.delay_for(2), 400)
  assert_eq(p.delay_for(3), 800)
  // capped
  assert_eq(p.delay_for(4), 1000)
  assert_eq(p.delay_for(10), 1000)
}

///|
test "exponential jitter stays within base bounds" {
  let p = RetryPolicy::new(5, ExponentialJitter(base_ms=100, max_ms=10000))
  // Jitter only subtracts, so the result is <= the pure exponential value
  // and > 0.
  let d = p.delay_for(2)
  assert_true(d <= 400)
  assert_true(d > 0)
}

///|
test "default policy is exponential with 3 retries" {
  let p = RetryPolicy::default()
  assert_eq(p.max_retries, 3)
  assert_eq(p.delay_for(0), 500)
  assert_eq(p.delay_for(1), 1000)
}

///|
test "parse_retry_after delta seconds" {
  assert_true(parse_retry_after("5") == Some(5000))
  assert_true(parse_retry_after("0") == Some(0))
}

///|
test "parse_retry_after rejects http-date" {
  assert_true(parse_retry_after("Wed, 21 Oct 2015 07:28:00 GMT") == None)
}

///|
test "is_retryable_error classification" {
  assert_true(is_retryable_error(Transport("x")))
  assert_true(is_retryable_error(ApiError(code=429, message="")))
  assert_true(is_retryable_error(ApiError(code=503, message="")))
  assert_false(is_retryable_error(ApiError(code=400, message="")))
  assert_false(is_retryable_error(Decode("x")))
}
