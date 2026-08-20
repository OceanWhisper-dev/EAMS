using EAMS2026.Application.Common;
using FluentAssertions;
using Microsoft.VisualStudio.TestTools.UnitTesting;

namespace EAMS2026.Tests;

[TestClass]
public class HtmlSanitizerTests
{
    [TestMethod]
    public void Sanitize_普通文本_原样保留()
    {
        HtmlSanitizer.Sanitize("hello world").Should().Be("hello world");
    }

    [TestMethod]
    public void Sanitize_Null_返回空()
    {
        HtmlSanitizer.Sanitize(null).Should().Be("");
    }

    [TestMethod]
    public void Sanitize_空字符串_返回空()
    {
        HtmlSanitizer.Sanitize("").Should().Be("");
    }

    [TestMethod]
    public void Sanitize_白名单标签_保留()
    {
        var html = "<p>段落</p><strong>粗体</strong><em>斜体</em><ul><li>列表</li></ul>";
        var result = HtmlSanitizer.Sanitize(html);
        result.Should().Contain("<p>");
        result.Should().Contain("<strong>");
        result.Should().Contain("<em>");
        result.Should().Contain("<ul>");
        result.Should().Contain("<li>");
    }

    [TestMethod]
    public void Sanitize_script标签_剥离()
    {
        var html = "<p>正常</p><script>alert('xss')</script><p>后面</p>";
        HtmlSanitizer.Sanitize(html).Should().NotContain("<script>");
    }

    [TestMethod]
    public void Sanitize_style标签_剥离()
    {
        var html = "<p>正常</p><style>body{background:red}</style><p>后面</p>";
        HtmlSanitizer.Sanitize(html).Should().NotContain("<style>");
    }

    [TestMethod]
    public void Sanitize_iframe标签_剥离()
    {
        var html = "<p>正常</p><iframe src='http://evil.com'></iframe><p>后面</p>";
        HtmlSanitizer.Sanitize(html).Should().NotContain("<iframe");
    }

    [TestMethod]
    public void Sanitize_事件属性_剥离()
    {
        var html = "<img src='x' onerror='alert(1)' /><p onclick='evil()'>点我</p>";
        var result = HtmlSanitizer.Sanitize(html);
        result.Should().NotContain("onerror");
        result.Should().NotContain("onclick");
    }

    [TestMethod]
    public void Sanitize_javascript协议_剥离()
    {
        var html = "<a href='javascript:alert(1)'>链接</a><img src='javascript:void(0)' />";
        var result = HtmlSanitizer.Sanitize(html);
        result.Should().NotContain("javascript:");
    }

    [TestMethod]
    public void Sanitize_style属性_白名单保留()
    {
        var html = "<p style='color:red;font-size:14px;position:fixed;'>文本</p>";
        var result = HtmlSanitizer.Sanitize(html);
        result.Should().Contain("color:red");
        result.Should().NotContain("position:fixed");
    }

    [TestMethod]
    public void Sanitize_table标签_保留()
    {
        var html = "<table><tr><td>单元格</td></tr></table>";
        var result = HtmlSanitizer.Sanitize(html);
        result.Should().Contain("<table>");
        result.Should().Contain("<td>");
    }

    [TestMethod]
    public void Sanitize_允许a标签href_保留()
    {
        var html = "<a href='https://example.com' target='_blank'>链接</a>";
        var result = HtmlSanitizer.Sanitize(html);
        result.Should().Contain("href=\"https://example.com\"");
        result.Should().Contain("</a>");
    }

    [TestMethod]
    public void Sanitize_允许img标签_保留()
    {
        var html = "<img src='https://example.com/pic.jpg' alt='图片' />";
        var result = HtmlSanitizer.Sanitize(html);
        result.Should().Contain("src=\"https://example.com/pic.jpg\"");
    }

    [TestMethod]
    public void Sanitize_不允许的标签_丢弃()
    {
        var html = "正常<svg onload='alert(1)'></svg><math><mi>x</mi></math>正常";
        var result = HtmlSanitizer.Sanitize(html);
        result.Should().NotContain("<svg");
        result.Should().NotContain("<math");
    }
}