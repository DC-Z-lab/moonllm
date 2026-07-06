///|
/// An LLM client bound to an OpenAI-compatible endpoint.
///
/// Construct with `Client::new`, optionally overriding `base_url`.
/// The default `base_url` targets the OpenAI public API; point it at any
/// OpenAI-compatible gateway (Azure, local vLLM, router services, ...).
pub struct Client {
  api_key : String
  base_url : String
  timeout_ms : Int
}

///|
/// Create a client with the given API key.
///
/// - `base_url` defaults to `https://api.openai.com/v1`.
/// - `timeout_ms` defaults to 60_000.
pub fn Client::new(
  api_key : String,
  base_url? : String = "https://api.openai.com/v1",
  timeout_ms? : Int = 60000,
) -> Client {
  // Normalize: strip any trailing slash so path joins are predictable.
  let base = if base_url.has_suffix("/") {
    base_url[:base_url.length() - 1].to_owned()
  } else {
    base_url
  }
  { api_key, base_url: base, timeout_ms }
}

///|
/// The chat completions endpoint URL for this client.
fn Client::chat_url(self : Client) -> String {
  self.base_url + "/chat/completions"
}

///|
/// Build a configured mio request client with auth + timeout applied.
fn Client::http(self : Client) -> @mio.RequestClient {
  @mio.RequestClient::builder()
  .default_header("Authorization", "Bearer " + self.api_key)
  .default_header("Content-Type", "application/json")
  .timeout(self.timeout_ms)
  .build()
}

///|
/// Perform a non-streaming chat completion.
///
/// Raises `LLMError` on transport failure, non-2xx status, or decode failure.
pub async fn Client::chat(
  self : Client,
  request : ChatRequest,
) -> ChatResponse raise LLMError {
  request.stream = false
  let http = self.http()
  let resp = http.post(self.chat_url()).json(request.to_json()).send() catch {
      err => raise Transport(err.to_string())
    }
  let code = resp.response.code
  let text = resp.text() catch { err => raise Decode(err.to_string()) }
  guard code >= 200 && code < 300 else { raise ApiError(code~, message=text) }
  let json = @json.parse(text) catch {
    err => raise Decode("invalid JSON: " + err.to_string())
  }
  @json.from_json(json) catch {
    err => raise Decode(err.to_string())
  }
}

///|
/// Whether an error is worth retrying: transport failures and
/// rate-limit / server errors (429, 5xx).
fn is_retryable(err : LLMError) -> Bool {
  match err {
    Transport(_) => true
    ApiError(code~, ..) => code == 429 || code >= 500
    _ => false
  }
}

///|
/// Perform a chat completion with automatic retries on transient failures.
///
/// Retries up to `max_retries` times with exponential backoff starting at
/// `base_delay_ms`. Non-retryable errors (4xx other than 429, decode errors)
/// are raised immediately.
pub async fn Client::chat_with_retry(
  self : Client,
  request : ChatRequest,
  max_retries? : Int = 3,
  base_delay_ms? : Int = 500,
) -> ChatResponse raise LLMError {
  let mut attempt = 0
  let mut delay = base_delay_ms
  for ;; {
    let result = Ok(self.chat(request)) catch { err => Err(err) }
    match result {
      Ok(resp) => return resp
      Err(err) => {
        if attempt >= max_retries || !is_retryable(err) {
          raise err
        }
        @async.sleep(delay) catch {
          e => raise Transport("interrupted during backoff: " + e.to_string())
        }
        attempt = attempt + 1
        delay = delay * 2
      }
    }
  }
}
