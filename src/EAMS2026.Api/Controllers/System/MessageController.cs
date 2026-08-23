using EAMS2026.Application.Common.Interfaces;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Application.Services;
using EAMS2026.Domain.Entities.System;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.System;

[Authorize]
[ApiController]
[Produces("application/json")]
[ProducesResponseType(200)]
[ProducesResponseType(400)]
[ProducesResponseType(401)]
[ProducesResponseType(404)]
[ProducesResponseType(500)]
[Route("api/message")]
public class MessageController : BaseController
{
    private readonly IMessageService _messageService;

    public MessageController(IMessageService messageService)
    {
        _messageService = messageService;
    }

    [Authorize(Policy = "message")]
    [HttpGet("received")]
    public async Task<IActionResult> GetReceived([FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        var (messages, unreadCount) = await _messageService.GetReceivedAsync(GetUserId(), page, pageSize);
        var total = await _messageService.GetReceivedCountAsync(GetUserId());
        return Success(new { messages, unreadCount, total });
    }

    [Authorize(Policy = "message")]
    [HttpGet("sent")]
    public async Task<IActionResult> GetSent([FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        var (messages, total) = await _messageService.GetSentAsync(GetUserId(), page, pageSize);
        return Success(new { messages, total });
    }

    /// <summary>
    /// 查询当前用户未读消息数（全局布局角标轮询用）。
    /// 设计说明：本端点为任意登录用户可读的"个人未读数"（仅返回当前用户自己的计数，
    /// 由 GetUserId 隔离，无越权面），故不挂 message 菜单策略——否则无 message 菜单
    /// 权限的用户在主布局轮询时会被 403 拦截，角标永远不显示。
    /// </summary>
    [HttpGet("unread-count")]
    public async Task<IActionResult> GetUnreadCount()
    {
        var count = await _messageService.GetUnreadCountAsync(GetUserId());
        return Success(count);
    }

    [Authorize(Policy = "message")]
    [HttpGet("{id}")]
    public async Task<IActionResult> GetById(long id)
    {
        // S-IDOR 修复：传当前用户校验接收者/发送者归属，防读取他人消息
        var data = await _messageService.GetByIdAsync(id, GetUserId());
        if (data == null)
            return NotFound("消息不存在");
        return Success(data);
    }

    [Authorize(Policy = "message")]
    [HttpGet("{id}/conversation")]
    public async Task<IActionResult> GetConversation(long id)
    {
        // S-IDOR 修复：传当前用户，会话仅限参与方可见
        var data = await _messageService.GetConversationAsync(id, GetUserId());
        return Success(data);
    }

    [Authorize(Policy = "message")]
    [HttpPost]
    public async Task<IActionResult> Send([FromBody] Message message)
    {
        var userName = User.Identity?.Name ?? "";
        message.SenderName = userName;
        var (success, msg) = await _messageService.SendAsync(message, GetUserId());
        if (success)
            return Success(msg);
        return Fail(msg);
    }

    [Authorize(Policy = "message")]
    [HttpPost("{id}/reply")]
    public async Task<IActionResult> Reply(long id, [FromBody] ReplyRequest request)
    {
        var userName = User.Identity?.Name ?? "";
        var (success, msg) = await _messageService.ReplyAsync(id, request.Content, GetUserId(), userName);
        if (success)
            return Success(msg);
        return Fail(msg);
    }

    [HttpPut("{id}/read")]
    public async Task<IActionResult> MarkAsRead(long id)
    {
        var (success, msg) = await _messageService.MarkAsReadAsync(id, GetUserId());
        if (success)
            return Success(msg);
        return Fail(msg);
    }

    [HttpPut("read-all")]
    public async Task<IActionResult> MarkAllAsRead()
    {
        var (success, msg) = await _messageService.MarkAllAsReadAsync(GetUserId());
        if (success)
            return Success(msg);
        return Fail(msg);
    }

    [Authorize(Policy = "message")]
    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(long id)
    {
        var (success, msg) = await _messageService.DeleteAsync(id, GetUserId());
        if (success)
            return Success(msg);
        return Fail(msg);
    }
}

public class ReplyRequest
{
    public string Content { get; set; } = string.Empty;
}