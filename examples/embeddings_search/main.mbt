///|
/// Semantic-search example: embed a small set of documents and a query, then
/// rank documents by cosine similarity to the query.
///
/// Environment:
///   MOONLLM_API_KEY    required
///   MOONLLM_BASE_URL   OpenAI-compatible base URL
///   MOONLLM_EMB_MODEL  embedding model (default: text-embedding-3-small)
///
///   moon run examples/embeddings_search --target native
async fn main {
  let key = @env.get_env_var("MOONLLM_API_KEY").unwrap_or("")
  guard key != "" else {
    println("error: set MOONLLM_API_KEY")
    return
  }
  let base_url = @env.get_env_var("MOONLLM_BASE_URL").unwrap_or(
    "https://api.openai.com/v1",
  )
  let model = @env.get_env_var("MOONLLM_EMB_MODEL").unwrap_or(
    "text-embedding-3-small",
  )
  let client = @llm.Client::new(key, base_url~)
  let docs = [
    "The cat sat on the warm windowsill in the sun.", "Quarterly revenue grew 12% driven by cloud services.",
    "To make espresso, tamp the grounds and extract for 25 seconds.",
  ]
  let query = "How do coffee machines work?"

  // Embed the documents in one batch call, and the query separately.
  let doc_resp = client.embeddings(@llm.EmbeddingRequest::of_batch(model, docs))
  let query_resp = client.embeddings(
    @llm.EmbeddingRequest::of_text(model, query),
  )
  let query_vec = query_resp.vector()
  println("query: \{query}\n")
  println("ranking by similarity:")

  // Score each document against the query.
  let mut best_idx = 0
  let mut best_score = -1.0
  for i in 0..<doc_resp.data.length() {
    let score = @llm.cosine_similarity(doc_resp.data[i].embedding, query_vec)
    println("  [\{score}] \{docs[i]}")
    if score > best_score {
      best_score = score
      best_idx = i
    }
  }
  println("\nbest match: \{docs[best_idx]}")
}
