// Tests for URL helpers and the ClientBuilder (offline).

///|
test "join_url handles slash combinations" {
  assert_eq(join_url("https://x/v1", "chat"), "https://x/v1/chat")
  assert_eq(join_url("https://x/v1/", "chat"), "https://x/v1/chat")
  assert_eq(join_url("https://x/v1", "/chat"), "https://x/v1/chat")
  assert_eq(join_url("https://x/v1/", "/chat"), "https://x/v1/chat")
}

///|
test "percent_encode leaves unreserved chars" {
  assert_eq(percent_encode("abcXYZ012-_.~"), "abcXYZ012-_.~")
}

///|
test "percent_encode escapes spaces and symbols" {
  assert_eq(percent_encode("a b"), "a%20b")
  assert_eq(percent_encode("a&b=c"), "a%26b%3Dc")
}

///|
test "build_query encodes pairs" {
  assert_eq(build_query([]), "")
  assert_eq(build_query([("q", "hello world")]), "q=hello%20world")
  assert_eq(build_query([("a", "1"), ("b", "2")]), "a=1&b=2")
}

///|
test "with_query chooses separator" {
  assert_eq(with_query("/models", []), "/models")
  assert_eq(with_query("/models", [("limit", "10")]), "/models?limit=10")
  assert_eq(with_query("/models?x=1", [("y", "2")]), "/models?x=1&y=2")
}

///|
test "client builder sets fields" {
  let client = ClientBuilder::new()
    .api_key("sk-test")
    .base_url("https://gw.example.com/v1/")
    .timeout_ms(12000)
    .organization("org-123")
    .header("X-Custom", "yes")
    .build()
  // base_url trailing slash is normalized away.
  assert_eq(client.base_url, "https://gw.example.com/v1")
  assert_eq(client.timeout_ms, 12000)
  assert_eq(client.api_key, "sk-test")
  assert_true(
    client.extra_headers.get("OpenAI-Organization") == Some("org-123"),
  )
  assert_true(client.extra_headers.get("X-Custom") == Some("yes"))
}

///|
test "client builder anthropic preset" {
  let client = ClientBuilder::new().api_key("k").anthropic().build()
  assert_true(client.auth == ApiKeyHeader)
  assert_eq(client.base_url, "https://api.anthropic.com/v1")
  assert_true(
    client.extra_headers.get("anthropic-version") == Some("2023-06-01"),
  )
}
