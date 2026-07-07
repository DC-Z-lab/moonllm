// Tests for the JSON Schema builder (offline).

///|
test "string schema with description" {
  let s = Schema::string(description="a name")
  let json = s.to_json().stringify()
  assert_true(json.contains("\"type\":\"string\""))
  assert_true(json.contains("a name"))
}

///|
test "enum schema lists values" {
  let s = Schema::enum_(["a", "b", "c"])
  let json = s.to_json().stringify()
  assert_true(json.contains("\"type\":\"string\""))
  assert_true(json.contains("\"enum\":[\"a\",\"b\",\"c\"]"))
}

///|
test "array schema wraps items" {
  let s = Schema::array(Schema::integer())
  let json = s.to_json().stringify()
  assert_true(json.contains("\"type\":\"array\""))
  assert_true(json.contains("\"items\""))
  assert_true(json.contains("\"integer\""))
}

///|
test "object schema with required" {
  let s = Schema::object(
    fields=[
      ("city", Schema::string(description="City name")),
      ("units", Schema::enum_(["celsius", "fahrenheit"])),
    ],
    required=["city"],
  )
  let json = s.to_json().stringify()
  assert_true(json.contains("\"type\":\"object\""))
  assert_true(json.contains("\"properties\""))
  assert_true(json.contains("\"city\""))
  assert_true(json.contains("\"units\""))
  assert_true(json.contains("\"required\":[\"city\"]"))
}

///|
test "nested object schema" {
  let s = Schema::object(fields=[
    (
      "location",
      Schema::object(
        fields=[("lat", Schema::number()), ("lng", Schema::number())],
        required=["lat", "lng"],
      ),
    ),
  ])
  let json = s.to_json().stringify()
  assert_true(json.contains("\"lat\""))
  assert_true(json.contains("\"lng\""))
}

///|
test "Tool::with_schema builds tool json" {
  let tool = Tool::with_schema(
    "get_weather",
    "Get the weather",
    Schema::object(fields=[("city", Schema::string())], required=["city"]),
  )
  let json = tool.to_json().stringify()
  assert_true(json.contains("\"type\":\"function\""))
  assert_true(json.contains("get_weather"))
  assert_true(json.contains("\"parameters\""))
  assert_true(json.contains("\"city\""))
}

///|
test "object schema without required omits the key" {
  let s = Schema::object(fields=[("x", Schema::boolean())])
  let json = s.to_json().stringify()
  assert_false(json.contains("\"required\""))
}
