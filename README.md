# moonllm

A **type-safe, OpenAI-compatible LLM client SDK for [MoonBit](https://www.moonbitlang.com/)**.

`moonllm` lets MoonBit programs talk to any OpenAI-compatible chat API
(OpenAI, Azure OpenAI, local vLLM/Ollama gateways, router services, …) with
strongly-typed requests and responses — instead of hand-assembling HTTP calls
and hand-parsing JSON.

## Features

Core chat:

- ✅ **Chat completions** — non-streaming, fully typed request/response, with
  the full OpenAI parameter set (temperature, top_p, penalties, seed, `n`,
  JSON mode / `response_format`, `logit_bias`, `tool_choice`, …) plus local
  request validation.
- ✅ **Streaming (SSE)** — incremental deltas via a callback, backed by a
  robust, spec-compliant Server-Sent-Events framer (multi-line `data:`,
  `event:`/`id:`/`retry:` fields, comments).
- ✅ **Tool / function calling** — advertise tools (with a type-safe JSON
  Schema builder), decode tool calls, and reassemble **streamed** tool-call
  fragments.
- ✅ **Multimodal input** — text + image messages (URL or base64 `data:` URI),
  with a fluent `MessageBuilder`.

More endpoints:

- ✅ **Embeddings** (+ cosine similarity helper), **Models**, **Moderations**
- ✅ **Legacy Completions**, **Image generation**, **Audio** (TTS + transcription)
- ✅ **Files**, **Batch**, **Fine-tuning**, and the newer **Responses** API

Multi-provider & operations:

- ✅ **Provider adapters** — translate the common request/response shape to and
  from **Anthropic** (Messages, incl. streaming + `tool_use`) and **Google
  Gemini** (`generateContent`).
- ✅ **Conversation management** — history, system prompt, token estimation and
  budget-based trimming.
- ✅ **Retry policies** — constant / exponential / jittered backoff, `Retry-After`
  parsing, configurable per call.
- ✅ **Usage tracking & logging** — aggregate tokens/cost across calls, pluggable
  request logging.
- ✅ **Client builder** — custom headers, organization id, auth scheme, timeout.
- ✅ **Any OpenAI-compatible endpoint** — just set `base_url`.

Built on [`oboard/mio`](https://mooncakes.io/docs/oboard/mio) for HTTPS
(pure-MoonBit TLS 1.3, no OpenSSL FFI) and the standard-library JSON derive.

> Runs on the **native** backend. Streaming relies on incremental socket reads.
> 142 offline unit tests cover parsing, serialization, and adapters.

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

Chat & requests:

| Type / function | Purpose |
| --- | --- |
| `Client::new(api_key, base_url?, timeout_ms?)` | Create a client |
| `ClientBuilder` | Headers, organization, auth scheme, timeout, `.anthropic()` preset |
| `Client::chat(request)` | Non-streaming completion → `ChatResponse` |
| `Client::chat_stream(request, on_delta)` | Streaming completion (text) → accumulated text |
| `Client::chat_stream_full(request, on_chunk)` | Streaming → text + assembled tool calls |
| `Client::chat_with_retry / chat_with_policy` | `chat` with backoff / an explicit `RetryPolicy` |
| `ChatRequest::new(model, messages)` | Build a request (chainable setters + `validate()`) |
| `Message::system/user/assistant/tool_result`, `MessageBuilder` | Message construction |
| `ContentPart::text/image_url/image_base64` | Multimodal content parts |
| `Tool`, `Tool::with_schema`, `Schema` | Tool definitions with a type-safe JSON Schema builder |
| `ChatResponse::text/tool_calls/finish_reason/total_tokens` | Response accessors |

Other endpoints & providers:

| Type / function | Purpose |
| --- | --- |
| `Client::embeddings / models / moderations` | Embeddings, model list, moderation |
| `Client::completion / generate_image / speech` | Legacy completions, images, TTS |
| `Client::files / create_batch / create_fine_tune / respond` | Files, Batch, Fine-tuning, Responses API |
| `anthropic_request_body / parse_anthropic_response` | OpenAI ↔ Anthropic translation |
| `gemini_request_body / parse_gemini_response` | OpenAI ↔ Gemini translation |
| `Conversation` | History, system prompt, token budget trimming |
| `RetryPolicy`, `Backoff` | Configurable retry / backoff |
| `UsageTracker`, `MemoryLogger` | Token/cost aggregation, request logging |
| `SSEParser`, `ToolCallAccumulator` | Low-level streaming primitives |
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

142 unit tests cover SSE framing, streaming-chunk and tool-call parsing,
request serialization and validation, multimodal encoding, the JSON Schema
builder, response/tool-call decoding, the Anthropic and Gemini adapters,
conversation/token budgeting, retry backoff, and usage tracking — all without
network access.

## Examples

Runnable examples live under `examples/` (each reads config from
`MOONLLM_API_KEY` / `MOONLLM_BASE_URL` / `MOONLLM_MODEL`):

```bash
moon run examples/chat_repl --target native        # streaming multi-turn chat
moon run examples/tool_agent --target native       # tool-calling loop
moon run examples/vision --target native           # image understanding
moon run examples/embeddings_search --target native # semantic search
moon run examples/json_mode --target native        # structured JSON output
```

## License

Apache-2.0.

## Acknowledgements

API surface inspired by the official OpenAI Python and TypeScript SDKs
(MIT-licensed). This is an independent, from-scratch MoonBit implementation.
