using System.Reflection;
using EAMS2026.Application.Services.Erp;
using FluentAssertions;
using Microsoft.VisualStudio.TestTools.UnitTesting;

namespace EAMS2026.Tests;

/// <summary>
/// 发货单删除保护服务测试：触发器 RAISERROR 行注释切换逻辑（纯静态函数，反射调用）
/// 验证与 PowerShell 脚本行为一致：只切换行首 --，保留行尾 /*-- */ 块注释
/// </summary>
[TestClass]
public class DelDispatchGuardServiceTests
{
    private const string EnabledDefinition = """
        CREATE TRIGGER [dbo].[t] ON [dbo].[x] AFTER DELETE AS
        BEGIN
            SET NOCOUNT ON
            RAISERROR(N'发货单删除功能已禁用！',11,1) /*-- 抛出自定义的异常*/
            INSERT INTO [t] ([c]) VALUES (1)
        END
        """;

    private const string DisabledDefinition = """
        CREATE TRIGGER [dbo].[t] ON [dbo].[x] AFTER DELETE AS
        BEGIN
            SET NOCOUNT ON
            -- RAISERROR(N'发货单删除功能已禁用！',11,1) /*-- 抛出自定义的异常*/
            INSERT INTO [t] ([c]) VALUES (1)
        END
        """;

    private static object InvokeStatic(string method, params object[] args)
    {
        var m = typeof(DelDispatchGuardService).GetMethod(method,
            BindingFlags.NonPublic | BindingFlags.Static)
            ?? throw new InvalidOperationException($"静态方法 {method} 未找到");
        return m.Invoke(null, args)!;
    }

    [TestMethod]
    public void IsRaiserrorEnabled_启用状态_返回true()
    {
        var result = (bool)InvokeStatic("IsRaiserrorEnabled", EnabledDefinition);
        result.Should().BeTrue();
    }

    [TestMethod]
    public void IsRaiserrorEnabled_注释状态_返回false()
    {
        var result = (bool)InvokeStatic("IsRaiserrorEnabled", DisabledDefinition);
        result.Should().BeFalse();
    }

    [TestMethod]
    public void ToggleRaiserrorLines_启用改禁用_行首加注释()
    {
        var (modified, count, changedLines) =
            ((string, int, List<string>))InvokeStatic("ToggleRaiserrorLines", EnabledDefinition, false);

        count.Should().Be(1);
        modified.Should().Contain("-- RAISERROR");
        // 行尾块注释 /*-- */ 必须保留（不被误改）
        modified.Should().Contain("/*-- 抛出自定义的异常*/");
        changedLines.Should().HaveCount(1);
    }

    [TestMethod]
    public void ToggleRaiserrorLines_禁用改启用_删除行首注释()
    {
        var (modified, count, _) =
            ((string, int, List<string>))InvokeStatic("ToggleRaiserrorLines", DisabledDefinition, true);

        count.Should().Be(1);
        // 行首 -- 被删除（不依赖缩进宽度断言，raw string 缩进会被裁剪）
        modified.Should().Contain("RAISERROR(N'发货单删除功能已禁用");
        modified.Should().NotContain("-- RAISERROR");
        // 块注释仍保留
        modified.Should().Contain("/*-- 抛出自定义的异常*/");
    }

    [TestMethod]
    public void ToggleRaiserrorLines_已是目标状态_不改动()
    {
        // 已在禁用状态再禁用 → 不改动
        var (_, countDisabled, _) =
            ((string, int, List<string>))InvokeStatic("ToggleRaiserrorLines", DisabledDefinition, false);
        countDisabled.Should().Be(0);

        // 已在启用状态再启用 → 不改动
        var (_, countEnabled, _) =
            ((string, int, List<string>))InvokeStatic("ToggleRaiserrorLines", EnabledDefinition, true);
        countEnabled.Should().Be(0);
    }

    [TestMethod]
    public void ToggleRaiserrorLines_无RAISERROR行_不改动()
    {
        var definition = "CREATE TRIGGER [dbo].[t] ON [dbo].[x] AFTER DELETE AS\nBEGIN\n    INSERT INTO [t] ([c]) VALUES (1)\nEND\n";
        var (modified, count, _) =
            ((string, int, List<string>))InvokeStatic("ToggleRaiserrorLines", definition, false);
        count.Should().Be(0);
        // 行尾换行会被统一规范化，用 TrimEnd 比较内容等价
        modified.TrimEnd('\n').Should().Be(definition.TrimEnd('\n'));
    }
}
