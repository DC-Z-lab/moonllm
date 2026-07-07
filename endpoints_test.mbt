// Tests for the embeddings / models / moderations endpoints (offline).

///|
test "embedding request: single text serializes to string input" {
  let req = EmbeddingRequest::of_text("text-embedding-3-small", "hello").dimensions(
    256,
  )
  let json = req.to_json().stringify()
  assert_true(json.contains("\"input\":\"hello\""))
  assert_true(json.contains("\"dimensions\":256"))
  assert_true(json.contains("text-embedding-3-small"))
}

///|
test "embedding request: batch serializes to array input" {
  let req = EmbeddingRequest::of_batch("m", ["a", "b", "c"])
  let json = req.to_json().stringify()
  assert_true(json.contains("\"input\":[\"a\",\"b\",\"c\"]"))
}

///|
test "embedding response decodes vectors" {
  let wire =
    #|{"model":"m","data":[{"index":0,"embedding":[0.1,0.2,0.3]}],"usage":{"prompt_tokens":2,"completion_tokens":0,"total_tokens":2}}
  let resp : EmbeddingResponse = @json.from_json(@json.parse(wire))
  assert_eq(resp.data.length(), 1)
  assert_eq(resp.vector().length(), 3)
  assert_eq(resp.vector()[1], 0.2)
}

///|
test "cosine similarity: identical vectors is 1" {
  let v = [1.0, 2.0, 3.0]
  let sim = cosine_similarity(v, v)
  assert_true((sim - 1.0).abs() < 1.0e-9)
}

///|
test "cosine similarity: orthogonal vectors is 0" {
  assert_eq(cosine_similarity([1.0, 0.0], [0.0, 1.0]), 0.0)
}

///|
test "cosine similarity: mismatched lengths is 0" {
  assert_eq(cosine_similarity([1.0], [1.0, 2.0]), 0.0)
}

///|
test "model list decodes ids" {
  let wire =
    #|{"object":"list","data":[{"id":"gpt-4o","object":"model","created":1,"owned_by":"openai"},{"id":"gpt-4o-mini","object":"model","created":2,"owned_by":"openai"}]}
  let list : ModelList = @json.from_json(@json.parse(wire))
  assert_true(list.ids() == ["gpt-4o", "gpt-4o-mini"])
}

///|
test "moderation response decodes flags" {
  let wire =
    #|{"model":"omni-moderation","results":[{"flagged":true,"categories":{"violence":true,"hate":false},"category_scores":{"violence":0.9,"hate":0.01}}]}
  let resp : ModerationResponse = @json.from_json(@json.parse(wire))
  assert_true(resp.any_flagged())
  assert_true(resp.results[0].flagged_categories() == ["violence"])
}

///|
test "moderation request serializes input and model" {
  let req = ModerationRequest::of_text("check this").model("omni-moderation")
  let json = req.to_json().stringify()
  assert_true(json.contains("\"input\":\"check this\""))
  assert_true(json.contains("omni-moderation"))
}
