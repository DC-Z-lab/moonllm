// Tests for the Responses API wrapper (offline).

///|
test "response request serializes fields" {
  let req = ResponseRequest::new("gpt-4o", "Tell me a joke")
    .instructions("Be funny")
    .max_output_tokens(100)
    .temperature(0.9)
  let json = req.to_json().stringify()
  assert_true(json.contains("\"input\":\"Tell me a joke\""))
  assert_true(json.contains("\"instructions\":\"Be funny\""))
  assert_true(json.contains("\"max_output_tokens\":100"))
  assert_true(json.contains("\"temperature\":0.9"))
}

///|
test "response result uses output_text shortcut" {
  let wire =
    #|{"id":"resp_1","model":"gpt-4o","status":"completed","output_text":"Here is a joke.","usage":{"prompt_tokens":5,"completion_tokens":4,"total_tokens":9}}
  let r : ResponseResult = @json.from_json(@json.parse(wire))
  assert_eq(r.output_text, "Here is a joke.")
  assert_eq(r.status, "completed")
  assert_eq(r.usage.unwrap().total_tokens, 9)
}

///|
test "response result walks output array when no shortcut" {
  let wire =
    #|{"id":"resp_2","model":"m","status":"completed","output":[{"type":"message","content":[{"type":"output_text","text":"Hello "},{"type":"output_text","text":"world"}]}]}
  let r : ResponseResult = @json.from_json(@json.parse(wire))
  assert_eq(r.output_text, "Hello world")
}

///|
test "response result empty output" {
  let wire =
    #|{"id":"resp_3","model":"m","status":"in_progress","output":[]}
  let r : ResponseResult = @json.from_json(@json.parse(wire))
  assert_eq(r.output_text, "")
  assert_eq(r.status, "in_progress")
}
