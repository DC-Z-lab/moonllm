# moonllm

A **type-safe, OpenAI-compatible LLM client SDK for [MoonBit](https://www.moonbitlang.com/)**.

`moonllm` lets MoonBit programs talk to any OpenAI-compatible chat API
(OpenAI, Azure OpenAI, local vLLM/Ollama gateways, router services, …) with
strongly-typed requests and responses — instead of hand-assembling HTTP calls
and hand-parsing JSON.

## Features

- ✅ **Chat completions** — non-streaming, fully typed request/response.
- ✅ **Streaming (SSE)** — incremental deltas via a callback, with a robust
  Server-Sent-Events parser.
- ✅ **Tool / function calling** — advertise tools, decode the model's tool calls.
- ✅ **Multimodal input** — text + image messages (URL or base64 `data:` URI).
- ✅ **Automatic retries** — exponential backoff on transport errors / 429 / 5xx.
- ✅ **Any OpenAI-compatible endpoint** — just set `base_url`.

Built on [`oboard/mio`](https://mooncakes.io/docs/oboard/mio) for HTTPS
(pure-MoonBit TLS 1.3, no OpenSSL FFI) and the standard-library JSON derive.

> Runs on the **native** backend. Streaming relies on incremental socket reads.

## Install

```bash
moon add DC-Z-lab/moonllm
```

Then import it in your package's `moon.pkg`:

```
import {
  "DC-Z-lab/moonllm" @llm,
  "moonbitlang/async",
}

supported_targets = "+native"
```

## Quick start

### Non-streaming chat

```moonbit
async fn main {
  let client = @llm.Client::new(
    "YOUR_API_KEY",
    base_url="https://api.openai.com/v1",
  )
  let request = @llm.ChatRequest::new("gpt-4o", [
    @llm.Message::system("You are a helpful assistant."),
    @llm.Message::user("Say hi in 3 words."),
  ]).max_tokens(50)
  let resp = client.chat(request)
  println(resp.text())
}
```

Run with:

```bash
moon run cmd/main --target native
```

### Streaming

```moonbit
let full = client.chat_stream(request, fn(delta) {
  // called for each incremental text fragment as it arrives
  println(delta)
})
println("full reply: \{full}")
```

### Tool calling

```moonbit
let weather_tool = @llm.Tool::{
  name: "get_weather",
  description: "Get the current weather for a city",
  parameters: @json.parse(
    #|{"type":"object","properties":{"city":{"type":"string"}},"required":["city"]}
  ),
}
let request = @llm.ChatRequest::new("gpt-4o", [
  @llm.Message::user("What's the weather in San Francisco?"),
]).tools([weather_tool])
let resp = client.chat(request)
// Inspect resp.choices[0].message.tool_calls, run the tool, then send back:
//   @llm.Message::tool_result(tool_call_id, result_json)
```

### Multimodal (vision)

```moonbit
let msg = @llm.Message::user_parts([
  @llm.ContentPart::text("What is in this image?"),
  @llm.ContentPart::image_url("https://example.com/cat.png"),
  // or: @llm.ContentPart::image_base64("image/png", base64_data)
])
let resp = client.chat(@llm.ChatRequest::new("gpt-4o", [msg]))
```

### Retries

```moonbit
let resp = client.chat_with_retry(request, max_retries=3, base_delay_ms=500)
```

## API overview

| Type / function | Purpose |
| --- | --- |
| `Client::new(api_key, base_url?, timeout_ms?)` | Create a client |
| `Client::chat(request)` | Non-streaming completion → `ChatResponse` |
| `Client::chat_stream(request, on_delta)` | Streaming completion → accumulated text |
| `Client::chat_with_retry(request, ...)` | `chat` with exponential backoff |
| `ChatRequest::new(model, messages)` | Build a request (chainable setters) |
| `Message::system/user/assistant/tool_result` | Message constructors |
| `Message::user_parts(parts)` | Multimodal message |
| `ContentPart::text/image_url/image_base64` | Multimodal content parts |
| `Tool` | A function definition for tool calling |
| `ChatResponse::text()` | Text of the first choice |
| `LLMError` | `Transport` / `ApiError` / `Decode` / `Stream` |

## Error handling

All calls raise `LLMError`:

- `Transport(msg)` — connection / TLS / timeout failure.
- `ApiError(code~, message~)` — non-2xx HTTP status, with the response body.
- `Decode(msg)` — malformed or unexpected response JSON.
- `Stream(msg)` — a streaming response ended or framed unexpectedly.

## Testing

```bash
moon test --target native
```

Unit tests cover SSE line framing, streaming-chunk parsing, request
serialization, multimodal encoding, and response/tool-call decoding — all
without network access.

## License

Apache-2.0.

## Acknowledgements

API surface inspired by the official OpenAI Python and TypeScript SDKs
(MIT-licensed). This is an independent, from-scratch MoonBit implementation.
