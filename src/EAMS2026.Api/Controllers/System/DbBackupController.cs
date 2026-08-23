using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.DTOs.System;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.System;

/// <summary>
/// 数据库备份控制器（DB-BACKUP 功能）：配置读写 / 手动备份 / 历史查询。
/// 权限：system-config（系统配置）。
/// </summary>
[ApiController]
[Route("api/system/db-backup")]
[Authorize(Policy = "system-config")]
public class DbBackupController : BaseController
{
    private readonly IDbBackupService _service;
    public DbBackupController(IDbBackupService service) { _service = service; }

    /// <summary>读取备份配置（含上次执行时间/结果）</summary>
    [HttpGet("config")]
    public async Task<IActionResult> GetConfig()
        => Success(await _service.GetConfigAsync());

    /// <summary>保存备份配置</summary>
    [HttpPut("config")]
    public async Task<IActionResult> UpdateConfig([FromBody] DbBackupConfigDto dto)
    {
        var (ok, msg) = await _service.UpdateConfigAsync(dto, GetUserId());
        return ok ? Success(msg) : Fail(msg);
    }

    /// <summary>手动立即执行一次备份</summary>
    [HttpPost("run")]
    public async Task<IActionResult> RunNow()
    {
        var (ok, msg) = await _service.RunNowAsync(GetUserId());
        return ok ? Success(msg) : Fail(msg);
    }

    /// <summary>从备份历史恢复数据库（pg_restore 覆盖当前库；恢复前自动备份当前库）</summary>
    [HttpPost("restore/{id:long}")]
    public async Task<IActionResult> Restore(long id)
    {
        var (ok, msg) = await _service.RestoreAsync(id, GetUserId());
        return ok ? Success(msg) : Fail(msg);
    }

    /// <summary>跨环境恢复：上传 .dump 备份文件</summary>
    [HttpPost("upload")]
    [RequestSizeLimit(2L * 1024 * 1024 * 1024)] // 2GB 上限
    public async Task<IActionResult> Upload(IFormFile file)
    {
        if (file == null || file.Length == 0)
            return Fail("请选择要上传的备份文件");
        await using var stream = file.OpenReadStream();
        var (ok, msg, fileName) = await _service.UploadAsync(stream, file.FileName, GetUserId());
        return ok ? Success(new { fileName }, msg) : Fail(msg);
    }

    /// <summary>跨环境恢复：检查上传的备份文件（pg_restore --list）</summary>
    [HttpPost("check")]
    public async Task<IActionResult> Check([FromBody] UploadFileRequest req)
    {
        if (string.IsNullOrWhiteSpace(req.FileName))
            return Fail("缺少文件名");
        return Success(await _service.CheckUploadAsync(req.FileName));
    }

    /// <summary>跨环境恢复：按上传文件执行恢复（覆盖当前库；恢复前自动备份当前库）</summary>
    [HttpPost("restore-upload")]
    public async Task<IActionResult> RestoreUpload([FromBody] UploadFileRequest req)
    {
        if (string.IsNullOrWhiteSpace(req.FileName))
            return Fail("缺少文件名");
        var (ok, msg) = await _service.RestoreUploadAsync(req.FileName, GetUserId());
        return ok ? Success(msg) : Fail(msg);
    }

    /// <summary>上传文件请求体（跨环境恢复用）</summary>
    public class UploadFileRequest
    {
        public string FileName { get; set; } = string.Empty;
    }

    /// <summary>分页查询备份历史</summary>
    [HttpGet("history")]
    public async Task<IActionResult> GetHistory(int page = 1, int pageSize = 20)
    {
        var (rows, total) = await _service.GetHistoryAsync(page, pageSize);
        return Success(new { rows, total });
    }

    /// <summary>下载备份文件（远程模式由服务端从 lxc137 拉回临时文件）</summary>
    [HttpGet("download/{id:long}")]
    public async Task<IActionResult> Download(long id)
    {
        var (ok, filePath, fileName) = await _service.DownloadAsync(id, GetUserId());
        if (!ok || string.IsNullOrEmpty(filePath))
            return NotFound(new { success = false, message = "备份文件不存在或已被清理" });
        // Q1 修复：远程模式拉回的 temp_ 临时文件在响应发送完成后删除（防本地 backups/ 累积）
        if (Path.GetFileName(filePath).StartsWith("temp_", StringComparison.OrdinalIgnoreCase))
        {
            HttpContext.Response.OnCompleted(() =>
            {
                try { if (global::System.IO.File.Exists(filePath)) global::System.IO.File.Delete(filePath); }
                catch { /* 尽力清理 */ }
                return Task.CompletedTask;
            });
        }
        return PhysicalFile(filePath, "application/octet-stream", fileName, enableRangeProcessing: true);
    }
}
