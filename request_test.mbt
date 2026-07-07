// Tests for the extended ChatRequest parameters and validation (offline).

///|
test "full params serialize" {
  let req = ChatRequest::new("gpt-4o", [Message::user("hi")])
    .temperature(0.7)
    .top_p(0.9)
    .frequency_penalty(0.5)
    .presence_penalty(-0.5)
    .seed(42)
    .n(2)
    .user("u123")
  let json = req.to_json().stringify()
  assert_true(json.contains("\"temperature\":0.7"))
  assert_true(json.contains("\"top_p\":0.9"))
  assert_true(json.contains("\"frequency_penalty\":0.5"))
  assert_true(json.contains("\"presence_penalty\":-0.5"))
  assert_true(json.contains("\"seed\":42"))
  assert_true(json.contains("\"n\":2"))
  assert_true(json.contains("\"user\":\"u123\""))
}

///|
test "json mode sets response_format" {
  let req = ChatRequest::new("gpt-4o", [Message::user("hi")]).json_mode()
  let json = req.to_json().stringify()
  assert_true(json.contains("\"response_format\""))
  assert_true(json.contains("\"json_object\""))
}

///|
test "response_format json_schema serializes" {
  let schema = @json.parse(
    (
      #|{"type":"object","properties":{"x":{"type":"number"}}}
    ),
  )
  let req = ChatRequest::new("gpt-4o", [Message::user("hi")]).response_format(
    JsonSchema(name="my_schema", schema~),
  )
  let json = req.to_json().stringify()
  assert_true(json.contains("\"json_schema\""))
  assert_true(json.contains("my_schema"))
}

///|
test "tool_choice variants serialize" {
  let auto = ChatRequest::new("m", [Message::user("x")])
    .tool_choice(Auto)
    .to_json()
    .stringify()
  assert_true(auto.contains("\"tool_choice\":\"auto\""))
  let forced = ChatRequest::new("m", [Message::user("x")])
    .tool_choice(Function("get_weather"))
    .to_json()
    .stringify()
  assert_true(forced.contains("get_weather"))
  assert_true(forced.contains("\"type\":\"function\""))
}

///|
test "logit_bias serializes" {
  let bias = { "50256": -100.0 }
  let json = ChatRequest::new("m", [Message::user("x")])
    .logit_bias(bias)
    .to_json()
    .stringify()
  assert_true(json.contains("\"logit_bias\""))
  assert_true(json.contains("50256"))
}

///|
test "validate: valid request passes" {
  let req = ChatRequest::new("gpt-4o", [Message::user("hi")]).temperature(1.0)
  assert_true(req.validate() is None)
}

///|
test "validate: empty model rejected" {
  let req = ChatRequest::new("", [Message::user("hi")])
  assert_true(req.validate() is Some(_))
}

///|
test "validate: empty messages rejected" {
  let req = ChatRequest::new("gpt-4o", [])
  assert_true(req.validate() is Some(_))
}

///|
test "validate: temperature out of range rejected" {
  let req = ChatRequest::new("gpt-4o", [Message::user("hi")]).temperature(3.0)
  assert_true(req.validate() is Some(_))
}

///|
test "validate: negative max_tokens rejected" {
  let req = ChatRequest::new("gpt-4o", [Message::user("hi")]).max_tokens(-5)
  assert_true(req.validate() is Some(_))
}

///|
test "validate: frequency_penalty out of range rejected" {
  let req = ChatRequest::new("gpt-4o", [Message::user("hi")]).frequency_penalty(
    5.0,
  )
  assert_true(req.validate() is Some(_))
}
