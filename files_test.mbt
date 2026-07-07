// Tests for files and batch endpoints (offline).

///|
test "file object decodes" {
  let wire =
    #|{"id":"file-1","bytes":1024,"created_at":1700000000,"filename":"data.jsonl","purpose":"batch"}
  let f : FileObject = @json.from_json(@json.parse(wire))
  assert_eq(f.id, "file-1")
  assert_eq(f.bytes, 1024L)
  assert_eq(f.filename, "data.jsonl")
  assert_eq(f.purpose, "batch")
}

///|
test "file list decodes" {
  let wire =
    #|{"object":"list","data":[{"id":"f1","bytes":1,"created_at":1,"filename":"a","purpose":"batch"},{"id":"f2","bytes":2,"created_at":2,"filename":"b","purpose":"batch"}]}
  let list : FileList = @json.from_json(@json.parse(wire))
  assert_eq(list.data.length(), 2)
  assert_eq(list.data[1].id, "f2")
}

///|
test "deletion result decodes" {
  let d : DeletionResult = @json.from_json(
    @json.parse("{\"id\":\"file-1\",\"deleted\":true}"),
  )
  assert_eq(d.id, "file-1")
  assert_true(d.deleted)
}

///|
test "batch request serializes with defaults" {
  let req = BatchRequest::new("file-abc")
  let json = req.to_json().stringify()
  assert_true(json.contains("file-abc"))
  assert_true(json.contains("\"endpoint\":\"/v1/chat/completions\""))
  assert_true(json.contains("\"completion_window\":\"24h\""))
}

///|
test "batch decodes with counts" {
  let wire =
    #|{"id":"batch_1","status":"in_progress","input_file_id":"file-1","request_counts":{"total":100,"completed":40,"failed":2}}
  let b : Batch = @json.from_json(@json.parse(wire))
  assert_eq(b.id, "batch_1")
  assert_eq(b.status, "in_progress")
  assert_eq(b.counts.total, 100)
  assert_eq(b.counts.completed, 40)
  assert_eq(b.counts.failed, 2)
  assert_false(b.is_terminal())
}

///|
test "batch terminal state detection" {
  let wire =
    #|{"id":"b","status":"completed","input_file_id":"f","output_file_id":"out-1","request_counts":{"total":1,"completed":1,"failed":0}}
  let b : Batch = @json.from_json(@json.parse(wire))
  assert_true(b.is_terminal())
  assert_true(b.output_file_id == Some("out-1"))
}
