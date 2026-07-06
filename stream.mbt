///|
/// A parsed delta from a streaming chat completion chunk.
pub(all) struct StreamChunk {
  /// Incremental text content, if any.
  content : String?
  /// The finish reason, present on the final chunk of a choice.
  finish_reason : String?
} derive(Eq, Debug)

///|
/// Parse one SSE `data:` payload (the JSON after `data: `) into a `StreamChunk`.
///
/// Returns `None` for payloads that carry no usable delta (e.g. role-only
/// opening chunks). Raises `LLMError::Decode` on malformed JSON.
pub fn parse_stream_data(payload : String) -> StreamChunk? raise LLMError {
  let json = @json.parse(payload) catch {
    err => raise Decode("stream chunk: " + err.to_string())
  }
  guard json is Object(obj) else { return None }
  guard obj.get("choices") is Some(Array(choices)) else { return None }
  guard choices.get(0) is Some(Object(choice)) else { return None }
  let content = match choice.get("delta") {
    Some(Object(delta)) =>
      match delta.get("content") {
        Some(String(s)) => Some(s)
        _ => None
      }
    _ => None
  }
  let finish_reason = match choice.get("finish_reason") {
    Some(String(s)) => Some(s)
    _ => None
  }
  if content is None && finish_reason is None {
    return None
  }
  Some({ content, finish_reason })
}

///|
/// Strip a single leading SSE field prefix (`data:` / `event:` ...) and the
/// optional single space after the colon, returning the field value.
///
/// Returns `None` for comment lines (starting with `:`) and blank lines.
pub fn parse_sse_line(line : String) -> (String, String)? {
  // Strip a trailing "\n" and/or "\r" left by the line framing.
  let mut end = line.length()
  if end > 0 && line[end - 1] == '\n' {
    end = end - 1
  }
  if end > 0 && line[end - 1] == '\r' {
    end = end - 1
  }
  let trimmed = line[:end].to_owned()
  if trimmed.length() == 0 || trimmed.has_prefix(":") {
    return None
  }
  match trimmed.find(":") {
    Some(idx) => {
      let field = trimmed[:idx].to_owned()
      let mut rest = trimmed[idx + 1:].to_owned()
      // SSE allows a single optional space after the colon.
      if rest.has_prefix(" ") {
        rest = rest[1:].to_owned()
      }
      Some((field, rest))
    }
    None => Some((trimmed, ""))
  }
}

///|
/// Perform a streaming chat completion.
///
/// `on_delta` is invoked for each incremental text fragment as it arrives.
/// Returns the fully accumulated assistant text once the stream completes.
///
/// Raises `LLMError` on transport failure, non-2xx status, or decode failure.
pub async fn Client::chat_stream(
  self : Client,
  request : ChatRequest,
  on_delta : (String) -> Unit,
) -> String raise LLMError {
  request.stream = true
  let url = self.chat_url()
  let headers = {
    "Authorization": "Bearer " + self.api_key,
    "Content-Type": "application/json",
    "Accept": "text/event-stream",
  }
  let body = request.to_json().stringify()
  let client = @mio.post_stream(url, headers~) catch {
    err => raise Transport(err.to_string())
  }
  // Ensure the underlying connection is always released.
  defer client.close()
  let acc = StringBuilder::new()
  let response = try {
    client.write(body)
    client.end_request()
  } catch {
    err => raise Transport(err.to_string())
  }
  guard response.code >= 200 && response.code < 300 else {
    let rest = client.read_all().binary().to_unchecked_string() catch {
        _ => ""
      }
    raise ApiError(code=response.code, message=rest)
  }
  // Read the body line by line, framing SSE events.
  for ;; {
    let line = client.read_until("\n") catch {
      err => raise Stream(err.to_string())
    }
    match line {
      None => break // EOF
      Some(l) =>
        match parse_sse_line(l) {
          Some(("data", payload)) => {
            if payload == "[DONE]" {
              break
            }
            match parse_stream_data(payload) {
              Some(chunk) =>
                if chunk.content is Some(text) {
                  acc.write_string(text)
                  on_delta(text)
                }
              None => ()
            }
          }
          _ => () // ignore other fields / blank lines
        }
    }
  }
  acc.to_string()
}
