using EAMS2026.Application.Services.System;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 消息服务测试：发送校验、回复、删除权限
/// </summary>
[TestClass]
public class MessageServiceTests
{
    private readonly Mock<IMessageRepository> _msgRepo = new();
    private readonly Mock<ILogger<MessageService>> _logger = new();

    private MessageService CreateService() => new(_msgRepo.Object, _logger.Object);

    [TestMethod]
    public async Task SendAsync_标题为空_返回失败()
    {
        var svc = CreateService();
        var (success, message) = await svc.SendAsync(new Message { Title = "", ReceiverId = 1 }, 1);
        success.Should().BeFalse();
        message.Should().Contain("标题");
    }

    [TestMethod]
    public async Task SendAsync_接收者为空_返回失败()
    {
        var svc = CreateService();
        var (success, message) = await svc.SendAsync(new Message { Title = "t", ReceiverId = 0 }, 1);
        success.Should().BeFalse();
        message.Should().Contain("接收者");
    }

    [TestMethod]
    public async Task SendAsync_正常_写入发送人与默认类型优先级()
    {
        var svc = CreateService();
        var msg = new Message { Title = "t", Content = "c", ReceiverId = 2 };
        var (success, _) = await svc.SendAsync(msg, userId: 9);
        success.Should().BeTrue();
        msg.SenderId.Should().Be(9);
        msg.CreatedBy.Should().Be(9);
        msg.Type.Should().Be("personal");
        msg.Priority.Should().Be("normal");
        _msgRepo.Verify(r => r.AddAsync(msg), Times.Once);
    }

    [TestMethod]
    public async Task ReplyAsync_原消息不存在_返回失败()
    {
        _msgRepo.Setup(r => r.GetByIdForUserAsync(99, It.IsAny<long>())).ReturnsAsync((Message?)null);
        var svc = CreateService();
        var (success, message) = await svc.ReplyAsync(99, "内容", 1, "甲");
        success.Should().BeFalse();
        message.Should().Contain("不存在");
    }

    [TestMethod]
    public async Task ReplyAsync_正常_生成回复消息()
    {
        _msgRepo.Setup(r => r.GetByIdForUserAsync(1, 3)).ReturnsAsync(new Message
        {
            Id = 1, Title = "原标题", SenderId = 2, SenderName = "乙",
            Type = "personal", Priority = "high"
        });
        var svc = CreateService();
        var (success, _) = await svc.ReplyAsync(1, "回复内容", userId: 3, userName: "甲");
        success.Should().BeTrue();
        _msgRepo.Verify(r => r.AddAsync(It.Is<Message>(m =>
            m.Title == "回复: 原标题" &&
            m.ReceiverId == 2 && m.ReceiverName == "乙" &&
            m.ParentId == 1 && m.Type == "personal" && m.Priority == "high")), Times.Once);
    }

    [TestMethod]
    public async Task DeleteAsync_消息不存在_返回失败()
    {
        _msgRepo.Setup(r => r.GetByIdAsync(99)).ReturnsAsync((Message?)null);
        var svc = CreateService();
        var (success, _) = await svc.DeleteAsync(99, 1);
        success.Should().BeFalse();
    }

    [TestMethod]
    public async Task DeleteAsync_非本人消息_无权删除()
    {
        _msgRepo.Setup(r => r.GetByIdAsync(1)).ReturnsAsync(new Message
        {
            Id = 1, SenderId = 10, ReceiverId = 11
        });
        var svc = CreateService();
        var (success, message) = await svc.DeleteAsync(1, userId: 99); // 既非发送者也非接收者
        success.Should().BeFalse();
        message.Should().Contain("无权");
    }

    [TestMethod]
    public async Task DeleteAsync_本人接收_可删除()
    {
        _msgRepo.Setup(r => r.GetByIdAsync(1)).ReturnsAsync(new Message
        {
            Id = 1, SenderId = 10, ReceiverId = 11
        });
        var svc = CreateService();
        var (success, _) = await svc.DeleteAsync(1, userId: 11);
        success.Should().BeTrue();
        _msgRepo.Verify(r => r.DeleteAsync(1), Times.Once);
    }
}
