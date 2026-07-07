// Tests for audio speech/transcription types (offline).

///|
test "speech request serializes fields" {
  let req = SpeechRequest::new("tts-1", "Hello world", "alloy")
    .response_format("wav")
    .speed(1.25)
  let json = req.to_json().stringify()
  assert_true(json.contains("tts-1"))
  assert_true(json.contains("\"input\":\"Hello world\""))
  assert_true(json.contains("\"voice\":\"alloy\""))
  assert_true(json.contains("\"response_format\":\"wav\""))
  assert_true(json.contains("\"speed\":1.25"))
}

///|
test "transcription response decodes" {
  let wire =
    #|{"text":"the quick brown fox","language":"english","duration":2.5}
  let resp = parse_transcription(wire)
  assert_eq(resp.text, "the quick brown fox")
  assert_true(resp.language == Some("english"))
  assert_true(resp.duration == Some(2.5))
}

///|
test "transcription minimal response" {
  let resp = parse_transcription("{\"text\":\"hi\"}")
  assert_eq(resp.text, "hi")
  assert_true(resp.language == None)
}

///|
test "speech format validation" {
  assert_true(is_valid_speech_format("mp3"))
  assert_true(is_valid_speech_format("wav"))
  assert_false(is_valid_speech_format("xyz"))
}
