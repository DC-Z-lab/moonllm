// Tests for token estimation and message utilities (offline).

///|
test "estimate_tokens_with respects ratio" {
  // 8 chars / 4.0 = 2 tokens (gpt-like)
  assert_eq(estimate_tokens_with("abcdefgh", GptLike), 2)
  // 8 chars / 3.5 = 2.28 -> ceil 3 (claude-like)
  assert_eq(estimate_tokens_with("abcdefgh", ClaudeLike), 3)
  // custom ratio
  assert_eq(estimate_tokens_with("abcdefgh", CharsPerToken(2.0)), 4)
}

///|
test "estimate_tokens_with empty is zero" {
  assert_eq(estimate_tokens_with("", GptLike), 0)
}

///|
test "estimate_tokens_by_words counts words" {
  // 3 words / 0.75 = 4
  assert_eq(estimate_tokens_by_words("one two three"), 4)
  assert_eq(estimate_tokens_by_words(""), 0)
  // extra whitespace does not inflate the count
  assert_eq(estimate_tokens_by_words("  a   b  "), 3)
}

///|
test "estimate_messages_tokens includes overhead" {
  let msgs = [Message::user("hello"), Message::assistant("hi")]
  let est = estimate_messages_tokens(msgs)
  // Each message adds >=4 overhead + priming 3, so well above raw token count.
  assert_true(est >= 11)
}

///|
test "estimate_cost computes dollars" {
  // 1000 prompt @ $0.005/1k + 500 completion @ $0.015/1k = 0.005 + 0.0075
  let cost = estimate_cost(
    1000,
    500,
    prompt_price_per_1k=0.005,
    completion_price_per_1k=0.015,
  )
  assert_true((cost - 0.0125).abs() < 1.0e-9)
}

///|
test "truncate_to_tokens keeps short text" {
  assert_eq(truncate_to_tokens("short", 100), "short")
}

///|
test "truncate_to_tokens clamps long text" {
  let long = "abcdefghijklmnopqrstuvwxyz0123456789"
  let out = truncate_to_tokens(long, 2, hint=CharsPerToken(4.0))
  // max_chars = 2 * 4 = 8
  assert_eq(out.length(), 8)
}

///|
test "render_transcript formats roles" {
  let t = render_transcript([Message::system("s"), Message::user("u")])
  assert_eq(t, "system: s\nuser: u")
}

///|
test "merge_consecutive collapses same-role turns" {
  let msgs = [
    Message::user("first"),
    Message::user("second"),
    Message::assistant("reply"),
  ]
  let merged = merge_consecutive(msgs)
  assert_eq(merged.length(), 2)
  assert_eq(merged[0].content.to_text(), "first\n\nsecond")
  assert_eq(merged[1].content.to_text(), "reply")
}

///|
test "merge_consecutive leaves alternating turns" {
  let msgs = [Message::user("a"), Message::assistant("b"), Message::user("c")]
  assert_eq(merge_consecutive(msgs).length(), 3)
}
