///|
/// A tool (function) definition advertised to the model.
pub(all) struct Tool {
  name : String
  description : String
  /// JSON Schema for the function parameters, as a `Json` value.
  parameters : Json
}

///|
pub impl ToJson for Tool with fn to_json(self : Tool) -> Json {
  Json::object({
    "type": Json::string("function"),
    "function": Json::object({
      "name": Json::string(self.name),
      "description": Json::string(self.description),
      "parameters": self.parameters,
    }),
  })
}

///|
/// A chat completion request. Build with `ChatRequest::new` and the
/// chainable setters, or construct the struct directly.
pub(all) struct ChatRequest {
  model : String
  messages : Array[Message]
  mut temperature : Double?
  mut max_tokens : Int?
  mut top_p : Double?
  mut stop : Array[String]?
  mut tools : Array[Tool]?
  mut stream : Bool
}

///|
/// Create a request for `model` with the given `messages`.
pub fn ChatRequest::new(
  model : String,
  messages : Array[Message],
) -> ChatRequest {
  {
    model,
    messages,
    temperature: None,
    max_tokens: None,
    top_p: None,
    stop: None,
    tools: None,
    stream: false,
  }
}

///|
pub fn ChatRequest::temperature(self : ChatRequest, t : Double) -> ChatRequest {
  self.temperature = Some(t)
  self
}

///|
pub fn ChatRequest::max_tokens(self : ChatRequest, n : Int) -> ChatRequest {
  self.max_tokens = Some(n)
  self
}

///|
pub fn ChatRequest::top_p(self : ChatRequest, p : Double) -> ChatRequest {
  self.top_p = Some(p)
  self
}

///|
pub fn ChatRequest::stop(self : ChatRequest, s : Array[String]) -> ChatRequest {
  self.stop = Some(s)
  self
}

///|
pub fn ChatRequest::tools(self : ChatRequest, t : Array[Tool]) -> ChatRequest {
  self.tools = Some(t)
  self
}

///|
pub impl ToJson for ChatRequest with fn to_json(self : ChatRequest) -> Json {
  let obj : Map[String, Json] = {
    "model": Json::string(self.model),
    "messages": self.messages.to_json(),
    "stream": Json::boolean(self.stream),
  }
  if self.temperature is Some(t) {
    obj["temperature"] = Json::number(t)
  }
  if self.max_tokens is Some(n) {
    obj["max_tokens"] = Json::number(n.to_double())
  }
  if self.top_p is Some(p) {
    obj["top_p"] = Json::number(p)
  }
  if self.stop is Some(s) {
    obj["stop"] = s.to_json()
  }
  if self.tools is Some(t) {
    obj["tools"] = t.to_json()
  }
  Json::object(obj)
}

///|
/// Convenience constructors for messages.
pub fn Message::system(text : String) -> Message {
  {
    role: System,
    content: Str(text),
    tool_calls: None,
    tool_call_id: None,
    name: None,
  }
}

///|
pub fn Message::user(text : String) -> Message {
  {
    role: User,
    content: Str(text),
    tool_calls: None,
    tool_call_id: None,
    name: None,
  }
}

///|
pub fn Message::assistant(text : String) -> Message {
  {
    role: Assistant,
    content: Str(text),
    tool_calls: None,
    tool_call_id: None,
    name: None,
  }
}

///|
/// Build a multimodal user message from content parts (text and/or images).
pub fn Message::user_parts(parts : Array[ContentPart]) -> Message {
  {
    role: User,
    content: Parts(parts),
    tool_calls: None,
    tool_call_id: None,
    name: None,
  }
}

///|
/// Build a `tool` role message carrying the result of a tool call.
pub fn Message::tool_result(tool_call_id : String, content : String) -> Message {
  {
    role: Tool,
    content: Str(content),
    tool_calls: None,
    tool_call_id: Some(tool_call_id),
    name: None,
  }
}

///|
/// A text content part.
pub fn ContentPart::text(s : String) -> ContentPart {
  Text(s)
}

///|
/// An image content part from a URL (`https://...` or a `data:` URI).
pub fn ContentPart::image_url(url : String) -> ContentPart {
  ImageUrl(url)
}

///|
/// An image content part from raw base64 data, wrapped as a `data:` URI.
///
/// `mime` is e.g. `"image/png"` or `"image/jpeg"`.
pub fn ContentPart::image_base64(mime : String, data : String) -> ContentPart {
  ImageUrl("data:" + mime + ";base64," + data)
}
