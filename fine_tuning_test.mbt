// Tests for the fine-tuning endpoint types (offline).

///|
test "fine tune request serializes" {
  let req = FineTuneRequest::new("gpt-4o-mini", "file-train")
    .validation_file("file-val")
    .suffix("my-model")
    .n_epochs(3)
  let json = req.to_json().stringify()
  assert_true(json.contains("gpt-4o-mini"))
  assert_true(json.contains("\"training_file\":\"file-train\""))
  assert_true(json.contains("\"validation_file\":\"file-val\""))
  assert_true(json.contains("\"suffix\":\"my-model\""))
  assert_true(json.contains("\"n_epochs\":3"))
}

///|
test "fine tune job decodes" {
  let wire =
    #|{"id":"ft-1","model":"gpt-4o-mini","status":"running","training_file":"file-train"}
  let job : FineTuneJob = @json.from_json(@json.parse(wire))
  assert_eq(job.id, "ft-1")
  assert_eq(job.status, "running")
  assert_false(job.is_done())
  assert_true(job.fine_tuned_model == None)
}

///|
test "fine tune job done state" {
  let wire =
    #|{"id":"ft-1","model":"m","status":"succeeded","training_file":"f","fine_tuned_model":"ft:gpt-4o-mini:my-model"}
  let job : FineTuneJob = @json.from_json(@json.parse(wire))
  assert_true(job.is_done())
  assert_true(job.fine_tuned_model == Some("ft:gpt-4o-mini:my-model"))
}

///|
test "fine tune job list decodes" {
  let wire =
    #|{"object":"list","data":[{"id":"ft-1","model":"m","status":"succeeded","training_file":"f"},{"id":"ft-2","model":"m","status":"running","training_file":"f"}]}
  let list : FineTuneJobList = @json.from_json(@json.parse(wire))
  assert_eq(list.data.length(), 2)
  assert_eq(list.data[0].id, "ft-1")
}
