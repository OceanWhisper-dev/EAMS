using System.Collections.Frozen;
using System.Text;
using System.Text.RegularExpressions;

namespace EAMS2026.Application.Common;

/// <summary>
/// 富文本 HTML 白名单净化器（存储型 XSS 防护）。
/// 允许常用排版标签，剥离 script/style/iframe/object 等可执行标签，
/// 删除所有 on* 事件属性与 javascript:/vbscript:/data:/file: 危险协议，
/// style 属性按 CSS 属性白名单清洗。
/// 使用位置：签呈 contentData.reasonDesc 保存入库前、打印渲染替换值。
/// </summary>
public static partial class HtmlSanitizer
{
    private static readonly HashSet<string> AllowedTags = new(StringComparer.OrdinalIgnoreCase)
    {
        "p", "br", "div", "span", "strong", "b", "em", "i", "u", "s", "strike",
        "ul", "ol", "li", "blockquote", "hr",
        "h1", "h2", "h3", "h4", "h5", "h6",
        "table", "thead", "tbody", "tfoot", "tr", "th", "td", "caption",
        "img", "a", "font", "sub", "sup", "code", "pre", "small", "big"
    };

    private static readonly FrozenDictionary<string, HashSet<string>> AllowedAttrs =
        new Dictionary<string, HashSet<string>>(StringComparer.OrdinalIgnoreCase)
        {
            ["a"]     = new(StringComparer.OrdinalIgnoreCase) { "href", "title", "target", "rel" },
            ["img"]   = new(StringComparer.OrdinalIgnoreCase) { "src", "alt", "width", "height", "title" },
            ["td"]    = new(StringComparer.OrdinalIgnoreCase) { "colspan", "rowspan", "width", "align" },
            ["th"]    = new(StringComparer.OrdinalIgnoreCase) { "colspan", "rowspan", "width", "align" },
            ["table"] = new(StringComparer.OrdinalIgnoreCase) { "width", "border", "align", "cellspacing", "cellpadding" },
            ["font"]  = new(StringComparer.OrdinalIgnoreCase) { "color", "size", "face" },
            ["ol"]    = new(StringComparer.OrdinalIgnoreCase) { "start", "type" },
            ["li"]    = new(StringComparer.OrdinalIgnoreCase) { "value" }
        }.ToFrozenDictionary();

    private static readonly HashSet<string> ForbiddenCssProps = new(StringComparer.OrdinalIgnoreCase)
    {
        "position", "behavior", "-moz-binding", "expression", "background-image", "content", "float"
    };

    [GeneratedRegex(@"^([a-zA-Z][a-zA-Z0-9-]*)")]
    private static partial Regex TagStartRegex();

    [GeneratedRegex(@"([a-zA-Z_:][-a-zA-Z0-9_:.]*)\s*(?:=\s*(""[^""]*""|'[^']*'|[^\s""'>]+))?")]
    private static partial Regex AttrRegex();
    private static readonly Regex EventAttrRegex = new(@"^on[a-z]", RegexOptions.IgnoreCase);

    /// <summary>净化 HTML：返回仅含白名单标签/属性、无事件属性、无危险协议的字符串</summary>
    public static string Sanitize(string? html)
    {
        if (string.IsNullOrWhiteSpace(html)) return string.Empty;

        // 1. 剥离危险块级标签及其内容
        html = Regex.Replace(html,
            @"<(script|style|iframe|frameset|frame|object|embed|link|meta|form|input|button|select|textarea|svg|math|template|noscript|applet|param|base|audio|video|source|track)[^>]*>[\s\S]*?</\1\s*>",
            "", RegexOptions.IgnoreCase | RegexOptions.Singleline);
        // 2. 剥离危险自闭合/单标签
        html = Regex.Replace(html,
            @"<(script|style|iframe|object|embed|link|meta|input|button|select|textarea|base|source|track|area)[^>]*/?>",
            "", RegexOptions.IgnoreCase);

        // 3. 逐标签白名单重建
        var sb = new StringBuilder(html.Length + 64);
        int i = 0;
        while (i < html.Length)
        {
            if (html[i] == '<')
            {
                int gt = html.IndexOf('>', i);
                if (gt < 0) { sb.Append(html[i]); i++; continue; }

                string tagPart = html.Substring(i + 1, gt - i - 1).Trim();
                if (tagPart.Length == 0 || tagPart[0] == '!' || tagPart[0] == '?')
                {
                    // 注释/声明 → 丢弃
                    i = gt + 1;
                    continue;
                }

                bool isClosing = tagPart[0] == '/';
                string namePart = isClosing ? tagPart.TrimStart('/').TrimStart() : tagPart;
                var m = TagStartRegex().Match(namePart);
                if (!m.Success)
                {
                    sb.Append("&lt;");
                    i++;
                    continue;
                }

                string tagName = m.Groups[1].Value;
                if (!AllowedTags.Contains(tagName))
                {
                    // 不允许的标签：丢弃标签本身，保留内部内容
                    i = gt + 1;
                    continue;
                }

                bool selfClosing = tagPart.TrimEnd().EndsWith('/');
                if (isClosing)
                {
                    sb.Append($"</{tagName}>");
                    i = gt + 1;
                    continue;
                }

                string attrsPart = namePart[m.Length..];
                var cleanAttrs = new StringBuilder();

                foreach (Match am in AttrRegex().Matches(attrsPart))
                {
                    string attrName = am.Groups[1].Value;
                    if (EventAttrRegex.IsMatch(attrName)) continue;

                    bool isStyle = attrName.Equals("style", StringComparison.OrdinalIgnoreCase);
                    var allow = AllowedAttrs.TryGetValue(tagName, out var extra) ? extra : null;
                    if (!isStyle && (allow == null || !allow.Contains(attrName))) continue;

                    string attrVal = am.Groups[2].Success
                        ? am.Groups[2].Value.Trim('\'', '"')
                        : "";

                    // 危险协议（仅 href/src）
                    if (attrName.Equals("href", StringComparison.OrdinalIgnoreCase) ||
                        attrName.Equals("src", StringComparison.OrdinalIgnoreCase))
                    {
                        string l = attrVal.Trim().ToLowerInvariant();
                        if (l.StartsWith("javascript:") || l.StartsWith("vbscript:") ||
                            l.StartsWith("data:") || l.StartsWith("file:"))
                            continue;
                    }

                    if (isStyle)
                    {
                        string safeCss = SanitizeStyle(attrVal);
                        if (string.IsNullOrWhiteSpace(safeCss)) continue;
                        cleanAttrs.Append($" style=\"{EscapeAttr(safeCss)}\"");
                        continue;
                    }

                    cleanAttrs.Append($" {attrName}=\"{EscapeAttr(attrVal)}\"");
                }

                sb.Append(selfClosing ? $"<{tagName}{cleanAttrs}/>" : $"<{tagName}{cleanAttrs}>");
                i = gt + 1;
            }
            else
            {
                sb.Append(html[i]);
                i++;
            }
        }

        return sb.ToString();
    }

    /// <summary>style 属性按 CSS 属性白名单清洗，剔除危险表达式/url()</summary>
    private static string SanitizeStyle(string styleVal)
    {
        var kept = new List<string>();
        foreach (var part in styleVal.Split(';'))
        {
            var p = part.Trim();
            if (p.Length == 0) continue;
            int colon = p.IndexOf(':');
            if (colon <= 0) continue;
            string prop = p[..colon].Trim().ToLowerInvariant();
            string val = p[(colon + 1)..].Trim();

            if (ForbiddenCssProps.Contains(prop)) continue;
            if (prop.StartsWith("mso", StringComparison.OrdinalIgnoreCase)) continue;
            if (val.ToLowerInvariant().Contains("expression") || val.Contains("/*") || val.Contains("url(")) continue;

            if (prop is "color" or "background" or "background-color" or "font-size" or "font-family"
                or "font-weight" or "font-style" or "text-align" or "text-decoration" or "vertical-align"
                or "border" or "border-top" or "border-bottom" or "border-left" or "border-right"
                or "border-collapse" or "width" or "height" or "padding" or "padding-top" or "padding-bottom"
                or "padding-left" or "padding-right" or "margin" or "line-height" or "letter-spacing"
                or "white-space")
            {
                kept.Add($"{prop}:{val}");
            }
        }
        return string.Join(";", kept);
    }

    private static string EscapeAttr(string s)
        => s.Replace("&", "&amp;").Replace("\"", "&quot;").Replace("<", "&lt;").Replace(">", "&gt;");
}