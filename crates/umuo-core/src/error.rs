//! 错误分类：把「一次失败的翻译」变成「用户能做的下一步」。
//!
//! PRD §7.5 要求错误不弹系统级警告框，只在结果卡片里给一条提示 + 可操作按钮
//! （重试 / 打开模型设置 / 检查网络）。所以这里的核心不是错误文案，而是
//! [`SuggestedAction`]：UI 直接照它渲染按钮，不需要自己判断「这个错误该不该给重试」。
//!
//! 分类的全部难点在 [`classify_http_error`]：各家 HTTP 状态码相同但语义不同
//! （同样的 429，可能是限流、可能是余额不足），必须读 body。

use std::time::Duration;

/// 结果卡片上可以给出的下一步动作。
///
/// 保持这个枚举很小是刻意的：每多一个动作，就要在 UI 上多一次取舍。
/// 只有一个当前模型（PRD §6.3），「换个模型」与「打开模型设置」是同一个去处，不再分开。
#[derive(Debug, Clone, Copy, PartialEq, Eq, serde::Serialize)]
#[serde(rename_all = "snake_case")]
pub enum SuggestedAction {
    /// 再发一次同样的请求（限流、超时、5xx）。
    Retry,
    /// 打开「模型」设置页：Key 无效、余额不足、配置缺失，或该换个模型（模型不可用、上下文超长、截断）。
    OpenModelSettings,
    /// 检查网络或代理（不可达、DNS、TLS）。
    CheckNetwork,
}

/// 内核错误分类。
///
/// 变体刻意按**用户视角**划分，而不是按 HTTP 状态码划分：同一个 429 既可能是
/// 限流（可重试），也可能是余额不足（不可重试），状态码本身不是可用的信息。
///
/// `Clone + PartialEq` 是必需的而不是顺手加的：流式事件（[`crate::wire::StreamEvent`]）
/// 要能复制与比较，于是错误类型必须跟着可复制——否则「同一次失败被报告两次」这类问题没法断言。
#[derive(Debug, Clone, PartialEq, thiserror::Error)]
pub enum CoreError {
    #[error("尚未配置 API Key")]
    MissingKey,

    #[error("API Key 无效或已失效")]
    InvalidKey,

    #[error("额度或余额不足")]
    InsufficientBalance,

    #[error("请求过于频繁")]
    RateLimited { retry_after: Option<Duration> },

    #[error("请求超时")]
    Timeout { after: Duration },

    #[error("供应商服务异常（HTTP {status}）")]
    ServerError { status: u16 },

    #[error("网络不可达：{message}")]
    Network { message: String },

    #[error("当前地区不可用")]
    RegionBlocked,

    #[error("模型不可用：{model}")]
    ModelUnavailable { model: String },

    /// 404 且错误体没提到模型：多半是接口地址不对（自定义端点的 Base URL 少了 `/v1`，
    /// 网关回 `Invalid URL (POST /chat/completions)`），也可能是模型名写错。
    ///
    /// 不并进 [`CoreError::ModelUnavailable`]：「模型不可用：未知」会让用户去换模型，
    /// 而真正要改的是地址。
    #[error("接口地址或模型名不对（HTTP 404）：请检查 Base URL 是否完整（例如少了 /v1）")]
    EndpointNotFound,

    #[error("请求超出模型上下文长度")]
    ContextTooLong,

    #[error("响应格式不符合预期：{detail}")]
    BadResponse { detail: String },

    #[error("请求已取消")]
    Cancelled,

    /// 静默翻译写回前发现前台应用被换掉了（PRD §5.4）。
    ///
    /// 这是**保护**而不是故障：译文已经翻好了，只是不敢往一个可能已经变了的目标里写。
    #[error("目标应用已切换，已放弃替换原文")]
    WriteTargetChanged,

    #[error("写回原文失败：{detail}")]
    WriteBackFailed { detail: String },

    /// 译文没说完（触到输出上限或连接中断），静默翻译拒绝拿它替换原文（审查 M4）。
    ///
    /// 只在写回路径上出现：浮窗照常显示半截译文并附一条提醒，用户自己判断。
    #[error("译文不完整（输出被截断），已放弃替换原文")]
    Truncated,

    /// 选了「自定义端点」却没填 Base URL。
    ///
    /// 单独一个变体是必要的：不拦的话请求会打到一个空 URL，
    /// 用户看到的是一条莫名其妙的网络错误，完全不知道是自己没填地址。
    #[error("自定义端点还没填 Base URL")]
    CustomEndpointMissing,

    /// 选了 Azure OpenAI 却还没填资源终结点。
    ///
    /// 与自定义端点同一个理由：不拦的话请求会打到一个空地址，
    /// 用户看到的是一条莫名其妙的网络错误，完全不知道是自己没填。
    #[error("Azure OpenAI 还没填资源终结点")]
    AzureEndpointMissing,

    #[error("没有可用的模型配置")]
    NoEngine,
}

impl CoreError {
    /// 结果卡片上要给出的按钮，按优先级排序。
    ///
    /// 每个错误的动作集是**产品决策**而不是实现细节：例如「Key 无效」不给重试，
    /// 因为重试只会再失败一次、并把真正该做的事（去设置里改 Key）藏在后面。
    pub fn actions(&self) -> Vec<SuggestedAction> {
        match self {
            CoreError::RateLimited { .. } | CoreError::Timeout { .. } => {
                vec![SuggestedAction::Retry, SuggestedAction::OpenModelSettings]
            }
            // 5xx 与限流一样是「供应商侧的临时问题」：等一下或换一家都可能成功。
            CoreError::ServerError { .. } => {
                vec![SuggestedAction::Retry, SuggestedAction::OpenModelSettings]
            }
            CoreError::Network { .. } => {
                vec![SuggestedAction::Retry, SuggestedAction::CheckNetwork]
            }
            CoreError::InvalidKey | CoreError::MissingKey | CoreError::InsufficientBalance => {
                vec![SuggestedAction::OpenModelSettings]
            }
            CoreError::ModelUnavailable { .. } | CoreError::EndpointNotFound => {
                vec![SuggestedAction::OpenModelSettings]
            }
            CoreError::ContextTooLong => {
                vec![SuggestedAction::OpenModelSettings, SuggestedAction::Retry]
            }
            CoreError::RegionBlocked => vec![
                SuggestedAction::OpenModelSettings,
                SuggestedAction::CheckNetwork,
            ],
            CoreError::BadResponse { .. } => vec![SuggestedAction::Retry],
            CoreError::Cancelled => vec![],
            // 写回失败不给「重试」：再点一次会重新翻译一遍再写一次，
            // 而在「目标已变」的情况下那正是我们要避免的行为。
            CoreError::WriteTargetChanged | CoreError::WriteBackFailed { .. } => vec![],
            // 截断多半是输出上限太小：换个模型最可能管用；连接中断的话重试也行。
            CoreError::Truncated => {
                vec![SuggestedAction::OpenModelSettings, SuggestedAction::Retry]
            }
            CoreError::CustomEndpointMissing
            | CoreError::AzureEndpointMissing
            | CoreError::NoEngine => {
                vec![SuggestedAction::OpenModelSettings]
            }
        }
    }
}

/// 把一次 HTTP 失败映射成 [`CoreError`]。
///
/// `body` 是响应体（可能为空、可能不是 JSON）。各家错误体形状不同，这里只做
/// **关键词匹配**而不是完整反序列化：这些错误体的字段在不同版本间变过，而我们要的
/// 只是「能不能重试」这一个判断，为它绑死 schema 不划算。
pub fn classify_http_error(status: u16, body: &str, retry_after: Option<Duration>) -> CoreError {
    let lower = body.to_ascii_lowercase();
    let has = |needle: &str| lower.contains(needle);

    // 5xx 最先判（审查 M6）：网关错误页里什么词都可能有（"balance" 出现在负载均衡的
    // 报错里），按关键词会把一次「等一下就好」的故障判成不可重试。
    if (500..600).contains(&status) {
        return CoreError::ServerError { status };
    }

    // 余额不足只认**明确的错误码**：429 配 "insufficient_quota" 是余额问题而非限流，
    // 两者的用户动作完全不同（一个是去充值，一个是等一下）。
    // 不认 "exceeded your current quota" 与裸的 "balance"：前者也是 Gemini 免费档
    // 每分钟限流的原话（RESOURCE_EXHAUSTED），后者太宽，误判后既不重试也不转移。
    // "credit balance is too low" 是 Anthropic 余额不足的固定文案（它没有专门的错误码）；
    // Moonshot 余额不足回 429 + `exceeded_current_quota_error`；
    // "arrear" 同时覆盖 arrears 与通义的 `Arrearage`。
    if has("insufficient_quota")
        || has("insufficient_balance")
        || has("insufficient balance")
        || has("credit balance is too low")
        || has("exceeded_current_quota_error")
        || has("arrear")
    {
        return CoreError::InsufficientBalance;
    }

    // Gemini 的配额与限流都是 RESOURCE_EXHAUSTED，等一下或换个模型就能好。
    if status == 429 || has("resource_exhausted") {
        return CoreError::RateLimited { retry_after };
    }

    if has("invalid_api_key")
        || has("incorrect api key")
        || has("api key not valid")
        || has("authentication_error")
        || has("invalid x-api-key")
    {
        return CoreError::InvalidKey;
    }

    if has("region") && (has("not supported") || has("unsupported") || has("restricted")) {
        return CoreError::RegionBlocked;
    }

    if has("context length")
        || has("context_length_exceeded")
        || has("maximum context")
        || has("too many tokens")
    {
        return CoreError::ContextTooLong;
    }

    // Anthropic 的模型不存在是 `not_found_error`（message 形如 `model: <名字>`）；
    // Gemini 是 `models/<名字> is not found for API version …`。
    if has("model_not_found")
        || has("not_found_error")
        || has("is not found for api version")
        || has("does not exist")
        || has("no such model")
        || has("unknown model")
        || has("model not found")
    {
        return CoreError::ModelUnavailable {
            model: extract_model_name(body).unwrap_or_else(|| "未知".to_string()),
        };
    }

    match status {
        401 | 403 => CoreError::InvalidKey,
        402 => CoreError::InsufficientBalance,
        // 没有「模型不存在」之类的关键词：取得出模型名才算模型问题，否则指向地址。
        404 => match extract_model_name(body) {
            Some(model) => CoreError::ModelUnavailable { model },
            None => CoreError::EndpointNotFound,
        },
        // 408 与 5xx 是「再试一次可能就好」，属于供应商侧的临时问题。
        408 => CoreError::Timeout {
            after: Duration::from_secs(0),
        },
        451 => CoreError::RegionBlocked,
        // 400 且没匹配到任何已知关键词：多半是参数/模型名问题。
        400 => CoreError::BadResponse {
            detail: summarize(body),
        },
        _ => CoreError::BadResponse {
            detail: format!("HTTP {status}：{}", summarize(body)),
        },
    }
}

/// 从错误体里救出一个模型名——只为了让提示文案能说清是哪个模型不可用。
///
/// 两条路径都试：结构化字段（`error.model`）优先，其次从 message 里挖引号包裹的词
/// （OpenAI 的 `model_not_found` 就只把模型名写在 message 里，形如
/// ``The model `gpt-9` does not exist``）。
///
/// 取出来的片段要过 [`redact_secrets`]：有的端点把**请求里的 Key** 引在同一句话里
/// （`The key 'sk-…' does not exist`）。被遮了说明它其实是 Key 而不是模型名，直接放弃。
fn extract_model_name(body: &str) -> Option<String> {
    let value: serde_json::Value = serde_json::from_str(body).ok()?;
    let structured = value
        .pointer("/error/model")
        .and_then(|v| v.as_str())
        .map(str::trim)
        .filter(|model| !model.is_empty())
        .map(str::to_string);
    let name = match structured {
        Some(model) => model,
        None => extract_quoted(value.pointer("/error/message").and_then(|v| v.as_str())?)?,
    };
    (redact_secrets(&name) == name).then_some(name)
}

/// 取出第一个被反引号/单引号/双引号包裹的片段。
///
/// 单引号还兼作英文撇号（`doesn't`、`isn't`）：开引号前面、闭引号后面都不能紧挨字母数字，
/// 否则「doesn't exist, isn't」会被切出 `t exist, isn` 这样的假片段。
fn extract_quoted(message: &str) -> Option<String> {
    let is_word = |c: Option<char>| c.is_some_and(|c| c.is_alphanumeric());
    for quote in ['`', '\'', '"'] {
        let positions: Vec<usize> = message.match_indices(quote).map(|(i, _)| i).collect();
        let before = |i: usize| message[..i].chars().next_back();
        let after = |i: usize| message[i + quote.len_utf8()..].chars().next();
        let opens = |i: usize| quote != '\'' || !is_word(before(i));
        let closes = |i: usize| quote != '\'' || !is_word(after(i));
        let Some(open) = positions.iter().position(|&i| opens(i)) else {
            continue;
        };
        let Some(&close) = positions[open + 1..].iter().find(|&&i| closes(i)) else {
            continue;
        };
        let start = positions[open] + quote.len_utf8();
        let candidate = message[start..close].trim();
        if !candidate.is_empty() {
            return Some(candidate.to_string());
        }
    }
    None
}

/// 错误体可能很长（有的供应商会回整段 Markdown），截断后再进 UI；
/// 同时经 [`redact_secrets`] 脱敏，防止第三方端点在 400/500 错误里原样回显 Key。
fn summarize(body: &str) -> String {
    let trimmed = body.trim();
    if trimmed.is_empty() {
        return "（空响应体）".to_string();
    }
    let redacted = redact_secrets(trimmed);
    let mut out: String = redacted.chars().take(200).collect();
    if redacted.chars().count() > 200 {
        out.push('…');
    }
    out
}

/// 把文本里像凭据的片段换成 `[REDACTED]`：供应商错误体、流内错误、代理与网络错误都要过它再进界面或日志。
///
/// 认的格式：`Bearer <token>`、`sk-…`（OpenAI 系与多数中转）、`AIza…`（Gemini）、
/// 恰好 32 位的独立十六进制串（Azure OpenAI 的 Key；后接 `.secret` 时连同智谱 Key 的后半段一起遮）、
/// [`is_prefixed_key`] 列出的网关前缀 Key，以及 URL 里的 `user:pass@`（只去凭据、留主机，方便排查）。
/// 宁可多遮一个长得像的请求 id，也不能让 Key 原样出现在浮窗或日志里。
pub fn redact_secrets(input: &str) -> String {
    let mut out = String::with_capacity(input.len());
    let mut rest = input;
    // 上一个原文字符是不是「词内」字符：32 位十六进制只在独立成词时才算 Key。
    let mut prev_word = false;
    while !rest.is_empty() {
        if let Some(after_bearer) = rest
            .strip_prefix("Bearer ")
            .or_else(|| rest.strip_prefix("bearer "))
        {
            out.push_str("Bearer [REDACTED]");
            let token_len = after_bearer
                .find(|c: char| c.is_whitespace() || matches!(c, '"' | '\'' | ',' | '}' | ')'))
                .unwrap_or(after_bearer.len());
            rest = &after_bearer[token_len..];
            prev_word = false;
            continue;
        }
        if let Some(after_scheme) = rest.strip_prefix("://") {
            // 主机部分到第一个路径、查询或空白为止；其中有 `@` 就说明带了凭据。
            let authority_len = after_scheme
                .find(|c: char| {
                    c.is_whitespace() || matches!(c, '/' | '?' | '#' | '"' | '\'' | ')' | '>')
                })
                .unwrap_or(after_scheme.len());
            if let Some(at) = after_scheme[..authority_len].rfind('@') {
                out.push_str("://[REDACTED]@");
                rest = &after_scheme[at + 1..];
                prev_word = false;
                continue;
            }
        }
        let token_len = rest
            .find(|c: char| !(c.is_ascii_alphanumeric() || c == '-' || c == '_'))
            .unwrap_or(rest.len());
        let token = &rest[..token_len];
        let azure_like =
            !prev_word && token_len == 32 && token.bytes().all(|b| b.is_ascii_hexdigit());
        let is_secret = (token.starts_with("sk-") && token_len >= 8)
            || (token.starts_with("AIza") && token_len >= 30)
            || azure_like
            || (!prev_word && is_prefixed_key(token));
        if is_secret {
            out.push_str("[REDACTED]");
            let mut secret_len = token_len;
            // 智谱 Key 是 `{32 位十六进制}.{secret}`：点号后面的才是真正的密钥，一起遮掉。
            if azure_like {
                if let Some(after_dot) = rest[token_len..].strip_prefix('.') {
                    let tail = after_dot
                        .find(|c: char| !c.is_ascii_alphanumeric())
                        .unwrap_or(after_dot.len());
                    if tail >= 16 {
                        secret_len += 1 + tail;
                    }
                }
            }
            rest = &rest[secret_len..];
            prev_word = false;
            continue;
        }
        if token_len > 0 {
            // 不是 Key 的词整个跳过：逐字重扫会是平方级，还会从词中间认出 `sk-`（`disk-…`、模型名）
            out.push_str(token);
            rest = &rest[token_len..];
            prev_word = true;
            continue;
        }
        let ch = rest.chars().next().unwrap();
        out.push(ch);
        rest = &rest[ch.len_utf8()..];
        prev_word = ch.is_alphanumeric() || ch == '-' || ch == '_';
    }
    out
}

/// 其他网关与供应商的带前缀 Key：Groq `gsk_`、Hugging Face `hf_`、xAI `xai-`、
/// `sk_`（ElevenLabs 等）、Perplexity `pplx-`。
///
/// 前缀之后必须是至少 20 位**纯字母数字**：真 Key 是一长串随机字符，而模型名
/// （`xai-grok-2`、`pplx-70b-online`）与 snake_case 标识符（`hf_model_name`）都带分隔符，不会被误遮。
fn is_prefixed_key(token: &str) -> bool {
    const PREFIXES: &[&str] = &["gsk_", "hf_", "xai-", "sk_", "pplx-"];
    PREFIXES.iter().any(|prefix| {
        token
            .strip_prefix(prefix)
            .is_some_and(|body| body.len() >= 20 && body.bytes().all(|b| b.is_ascii_alphanumeric()))
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn secs(n: u64) -> Duration {
        Duration::from_secs(n)
    }

    #[test]
    fn quota_exhausted_on_429_is_not_treated_as_rate_limit() {
        // 这是本模块存在的理由：同样的状态码，用户该做的事完全不同。
        let body = r#"{"error":{"message":"You exceeded your current quota","type":"insufficient_quota"}}"#;
        let err = classify_http_error(429, body, Some(secs(20)));
        assert!(matches!(err, CoreError::InsufficientBalance));
        assert_eq!(err.actions(), vec![SuggestedAction::OpenModelSettings]);
    }

    #[test]
    fn genuine_rate_limit_keeps_retry_and_honours_retry_after() {
        let body = r#"{"error":{"message":"Rate limit reached","type":"rate_limit_exceeded"}}"#;
        let err = classify_http_error(429, body, Some(secs(7)));
        match err {
            CoreError::RateLimited { retry_after } => assert_eq!(retry_after, Some(secs(7))),
            other => panic!("期望 RateLimited，实际 {other:?}"),
        }
        assert_eq!(
            err.actions(),
            vec![SuggestedAction::Retry, SuggestedAction::OpenModelSettings]
        );
    }

    #[test]
    fn gemini_free_tier_quota_on_429_is_a_rate_limit_not_a_balance_problem() {
        // 审查 M6：Gemini 免费档一分钟内连发几次就是这句话，等几秒就好。
        let body = r#"{"error":{"code":429,"message":"You exceeded your current quota, please check your plan and billing details.","status":"RESOURCE_EXHAUSTED"}}"#;
        let err = classify_http_error(429, body, None);
        assert!(matches!(err, CoreError::RateLimited { .. }), "{err:?}");
    }

    #[test]
    fn a_gateway_error_page_mentioning_balance_is_a_server_error() {
        let body = "<html><body>502 Bad Gateway: load balancer upstream unavailable</body></html>";
        let err = classify_http_error(502, body, None);
        assert_eq!(err, CoreError::ServerError { status: 502 });
        // 非 5xx 也不能因为一个裸词就判成余额不足。
        let err = classify_http_error(
            400,
            r#"{"error":{"message":"balance field is invalid"}}"#,
            None,
        );
        assert!(!matches!(err, CoreError::InsufficientBalance), "{err:?}");
    }

    #[test]
    fn explicit_balance_codes_still_win() {
        for (status, body) in [
            (
                402,
                r#"{"error":{"message":"Insufficient Balance","type":"unknown_error"}}"#,
            ),
            (
                400,
                r#"{"type":"error","error":{"type":"invalid_request_error","message":"Your credit balance is too low to access the Anthropic API."}}"#,
            ),
            (429, r#"{"error":{"code":"insufficient_balance"}}"#),
            (
                429,
                r#"{"error":{"type":"exceeded_current_quota_error","message":"Your account is suspended"}}"#,
            ),
            (
                400,
                r#"{"code":"Arrearage","message":"Access denied, please make sure your account is in good standing."}"#,
            ),
        ] {
            assert_eq!(
                classify_http_error(status, body, None),
                CoreError::InsufficientBalance,
                "{body}"
            );
        }
    }

    #[test]
    fn a_truncated_translation_points_at_the_model_settings() {
        // 截断是在「成功」之后才判的：文本已经显示了，由用户决定要不要换模型再来。
        assert!(CoreError::Truncated
            .actions()
            .contains(&SuggestedAction::OpenModelSettings));
    }

    #[test]
    fn a_network_failure_offers_retry_and_a_network_check_but_no_local_fallback() {
        // 本机模型自动回落已退出（PRD §6.3）：断网时只给重试与检查网络。
        let error = CoreError::Network {
            message: "dns".to_string(),
        };
        assert_eq!(
            error.actions(),
            vec![SuggestedAction::Retry, SuggestedAction::CheckNetwork]
        );
    }

    #[test]
    fn anthropic_auth_error_maps_to_invalid_key() {
        let body = r#"{"type":"error","error":{"type":"authentication_error","message":"invalid x-api-key"}}"#;
        let err = classify_http_error(401, body, None);
        assert!(matches!(err, CoreError::InvalidKey));
        // Key 错了不给重试：重试只会再错一次，把该做的事推到后面。
        assert_eq!(err.actions(), vec![SuggestedAction::OpenModelSettings]);
    }

    #[test]
    fn context_length_errors_are_recognised() {
        let body = r#"{"error":{"message":"This model's maximum context length is 8192 tokens"}}"#;
        let err = classify_http_error(400, body, None);
        assert!(matches!(err, CoreError::ContextTooLong));
    }

    #[test]
    fn unknown_model_is_extracted_by_name_for_the_message() {
        let body =
            r#"{"error":{"message":"The model `gpt-9` does not exist","code":"model_not_found"}}"#;
        let err = classify_http_error(404, body, None);
        match err {
            CoreError::ModelUnavailable { model } => assert_eq!(model, "gpt-9"),
            other => panic!("期望 ModelUnavailable，实际 {other:?}"),
        }
    }

    #[test]
    fn a_key_quoted_in_a_not_found_message_is_never_shown_as_the_model_name() {
        // 运行时拼出假 Key：源码里不出现完整的 Key 格式。
        let key = format!("sk-live-{}", "abcdef1234567890xyz");
        let bodies = [
            format!(r#"{{"error":{{"message":"The key '{key}' does not exist"}}}}"#),
            format!(r#"{{"error":{{"message":"model_not_found","model":"{key}"}}}}"#),
        ];
        for body in bodies {
            let err = classify_http_error(404, &body, None);
            assert!(!err.to_string().contains("sk-live"), "{err}");
            assert_eq!(
                err,
                CoreError::ModelUnavailable {
                    model: "未知".to_string()
                }
            );
        }
    }

    #[test]
    fn apostrophes_in_contractions_are_not_taken_as_quotes() {
        let body = r#"{"error":{"message":"That model doesn't exist and isn't available","code":"model_not_found"}}"#;
        assert_eq!(
            classify_http_error(404, body, None),
            CoreError::ModelUnavailable {
                model: "未知".to_string()
            }
        );
        // 缩写之后真正被引号包住的模型名照样取得出来。
        let body = r#"{"error":{"message":"Sorry, that model doesn't exist: 'gpt-9'","code":"model_not_found"}}"#;
        assert_eq!(
            classify_http_error(404, body, None),
            CoreError::ModelUnavailable {
                model: "gpt-9".to_string()
            }
        );
    }

    #[test]
    fn a_bare_404_without_a_model_name_points_at_the_endpoint_address() {
        // 自定义端点的 Base URL 少了 /v1：网关回 404，跟模型无关。
        for body in [
            r#"{"error":{"message":"Invalid URL (POST /chat/completions)","type":"invalid_request_error"}}"#,
            "404 page not found",
            "",
        ] {
            let err = classify_http_error(404, body, None);
            assert!(
                !matches!(err, CoreError::ModelUnavailable { .. }),
                "{body}: {err:?}"
            );
            assert!(err.to_string().contains("地址"), "{err}");
            assert_eq!(err.actions(), vec![SuggestedAction::OpenModelSettings]);
        }
        // 明确说了模型不存在的照旧。
        let body = r#"{"error":{"message":"The model `gpt-9` does not exist"}}"#;
        assert_eq!(
            classify_http_error(404, body, None),
            CoreError::ModelUnavailable {
                model: "gpt-9".to_string()
            }
        );
    }

    #[test]
    fn anthropic_and_gemini_unknown_model_404s_stay_model_errors() {
        // 这两家的「模型不存在」不用 model_not_found 之类的字样，不能被当成地址问题。
        for body in [
            r#"{"type":"error","error":{"type":"not_found_error","message":"model: claude-9"}}"#,
            r#"{"error":{"code":404,"message":"models/gemini-9 is not found for API version v1beta, or is not supported for generateContent.","status":"NOT_FOUND"}}"#,
        ] {
            let err = classify_http_error(404, body, None);
            assert!(
                matches!(err, CoreError::ModelUnavailable { .. }),
                "{body}: {err:?}"
            );
        }
    }

    #[test]
    fn bare_500_is_retryable_but_summarised() {
        let err = classify_http_error(503, "", None);
        assert_eq!(
            err.actions(),
            vec![SuggestedAction::Retry, SuggestedAction::OpenModelSettings]
        );
    }

    #[test]
    fn long_error_bodies_are_truncated_before_reaching_the_ui() {
        let body = "x".repeat(1000);
        let err = classify_http_error(400, &body, None);
        match err {
            CoreError::BadResponse { detail } => {
                assert!(
                    detail.chars().count() <= 201,
                    "摘要未截断：{}",
                    detail.len()
                );
            }
            other => panic!("期望 BadResponse，实际 {other:?}"),
        }
    }

    #[test]
    fn a_missing_custom_endpoint_points_at_settings() {
        // 唯一有用的动作就是「去设置里把地址填上」。
        assert_eq!(
            CoreError::CustomEndpointMissing.actions(),
            vec![SuggestedAction::OpenModelSettings]
        );
    }

    #[test]
    fn cancellation_offers_no_action() {
        assert!(CoreError::Cancelled.actions().is_empty());
    }

    #[test]
    fn write_back_failures_offer_no_retry() {
        // 重试会重新翻译并再写一次，而那正是「目标已变」时要避免的行为；
        // 换模型更救不了「目标应用切走了」。
        for error in [
            CoreError::WriteTargetChanged,
            CoreError::WriteBackFailed {
                detail: "目标不可写".to_string(),
            },
        ] {
            assert!(error.actions().is_empty(), "{error:?} 不该给任何动作");
        }
    }

    #[test]
    fn error_summary_redacts_echoed_api_keys_and_bearer_tokens() {
        let body = r#"{"error":{"message":"Upstream rejected Bearer sk-proj-1234567890abcdef and key sk-abcdef123456"}}"#;
        let err = classify_http_error(400, body, None);
        match err {
            CoreError::BadResponse { detail } => {
                assert!(!detail.contains("sk-proj-1234567890abcdef"), "{detail}");
                assert!(!detail.contains("sk-abcdef123456"), "{detail}");
                assert!(detail.contains("[REDACTED]"), "{detail}");
            }
            other => panic!("期望 BadResponse，实际 {other:?}"),
        }
    }

    #[test]
    fn gemini_and_azure_keys_are_redacted_too() {
        // 运行时拼出假 Key：源码里不出现完整的 Key 格式，免得被密钥扫描当成真泄露
        let gemini = format!("AIza{}", "SyA1234567890abcdefghijklmnopqrstuv");
        let azure = "0123456789abcdef0123456789ABCDEF";
        let text = format!("key={gemini} api-key: {azure} end");
        let redacted = redact_secrets(&text);
        assert!(!redacted.contains(gemini.as_str()), "{redacted}");
        assert!(!redacted.contains(azure), "{redacted}");
        assert!(
            redacted.starts_with("key=") && redacted.ends_with(" end"),
            "{redacted}"
        );
    }

    #[test]
    fn a_zhipu_key_is_redacted_as_a_whole_including_its_secret_half() {
        // 智谱 Key 形如 `{32 位十六进制 id}.{16 位 secret}`：只遮前半会把真正的 secret 露出来。
        let secret = format!("{}{}", "AbCdEfGh", "1234WxYz");
        let key = format!("{}.{secret}", "0123456789abcdef0123456789abcdef");
        let redacted = redact_secrets(&format!("Authorization failed for {key}, retry"));
        assert!(!redacted.contains(secret.as_str()), "{redacted}");
        assert_eq!(redacted, "Authorization failed for [REDACTED], retry");
    }

    #[test]
    fn common_prefixed_keys_from_other_gateways_are_redacted() {
        // Groq、Hugging Face、xAI、ElevenLabs 一类、Perplexity：自定义端点常用的中转与网关。
        let body = "A1b2C3d4E5f6G7h8I9j0K1l2M3n4O5p6";
        for prefix in ["gsk_", "hf_", "xai-", "sk_", "pplx-"] {
            let key = format!("{prefix}{body}");
            let redacted = redact_secrets(&format!("bad key: {key}."));
            assert_eq!(redacted, "bad key: [REDACTED].", "{prefix}");
        }
    }

    #[test]
    fn prefix_lookalikes_in_ordinary_text_are_left_alone() {
        // 模型名、snake_case 标识符、词中间出现的前缀都不是 Key。
        let text = "model xai-grok-2 pplx-70b-online hf_model_repository_name_here \
                    task_runner_identifier_abcdefghijk mask_ABCDEFGHIJKLMNOPQRSTUVWX gsk_short";
        assert_eq!(redact_secrets(text), text);
    }

    #[test]
    fn longer_hex_runs_and_ordinary_words_are_left_alone() {
        // 只认恰好 32 位的独立十六进制串：64 位的哈希、普通单词与数字不动。
        let sha = "a".repeat(64);
        let text = format!("model gpt-4o-mini status 429 hash {sha} id deadbeef");
        assert_eq!(redact_secrets(&text), text);
    }

    #[test]
    fn words_that_merely_contain_a_key_prefix_are_kept_and_long_input_stays_fast() {
        assert_eq!(
            redact_secrets("disk-12345678 whisk-large-v3"),
            "disk-12345678 whisk-large-v3"
        );
        assert_eq!(redact_secrets("key sk-abcdefgh1234"), "key [REDACTED]");
        let long = "a".repeat(200_000);
        let started = std::time::Instant::now();
        assert_eq!(redact_secrets(&long), long);
        assert!(started.elapsed() < std::time::Duration::from_millis(500));
    }

    #[test]
    fn credentials_in_urls_are_redacted() {
        let redacted = redact_secrets("代理 socks5://alice:s3cret@proxy.example:1080 连不上");
        assert!(!redacted.contains("alice"), "{redacted}");
        assert!(!redacted.contains("s3cret"), "{redacted}");
        assert!(
            redacted.contains("proxy.example:1080"),
            "主机留着，方便排查：{redacted}"
        );
        assert_eq!(
            redact_secrets("https://api.example.com/v1?x=1"),
            "https://api.example.com/v1?x=1",
            "没有凭据的地址原样保留"
        );
    }
}
