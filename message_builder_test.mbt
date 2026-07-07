// Tests for MessageBuilder and message helpers (offline).

///|
test "builder single text collapses to string content" {
  let msg = MessageBuilder::user().text("hi").build()
  assert_true(msg.content is Str("hi"))
  assert_false(msg.has_image())
}

///|
test "builder multi-part becomes parts" {
  let msg = MessageBuilder::user()
    .text("look:")
    .image_url("https://x/1.png")
    .image_url("https://x/2.png")
    .build()
  assert_true(msg.has_image())
  assert_eq(msg.image_count(), 2)
  let json = msg.to_json().stringify()
  assert_true(json.contains("\"type\":\"text\""))
  assert_true(json.contains("\"type\":\"image_url\""))
}

///|
test "builder image_base64 wraps data uri" {
  let msg = MessageBuilder::user().image_base64("image/png", "AAAA").build()
  let json = msg.to_json().stringify()
  assert_true(json.contains("data:image/png;base64,AAAA"))
}

///|
test "builder part_count and name" {
  let b = MessageBuilder::assistant().text("a").text("b").name("bot")
  assert_eq(b.part_count(), 2)
  let msg = b.build()
  assert_true(msg.name == Some("bot"))
  assert_true(msg.role == Assistant)
}

///|
test "image helpers on plain message" {
  let m = Message::user("just text")
  assert_false(m.has_image())
  assert_eq(m.image_count(), 0)
}
