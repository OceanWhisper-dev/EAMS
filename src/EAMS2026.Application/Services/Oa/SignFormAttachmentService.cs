using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;

namespace EAMS2026.Application.Services.Oa;

public class SignFormAttachmentService : ISignFormAttachmentService
{
    private readonly ISignFormAttachmentRepository _repo;

    public SignFormAttachmentService(ISignFormAttachmentRepository repo)
    {
        _repo = repo;
    }

    public async Task<(bool Success, string Message, long Id)> UploadAsync(long signFormId, string fileName, string fileType, byte[] fileData, long userId)
    {
        if (fileData == null || fileData.Length == 0) return (false, "文件内容为空", 0);
        if (string.IsNullOrEmpty(fileName)) return (false, "文件名为空", 0);

        var attachment = new Domain.Entities.Oa.SignFormAttachment
        {
            SignFormId = signFormId,
            FileName = fileName,
            FileType = fileType,
            FileSize = fileData.Length,
            FileData = fileData,
            UploadedBy = userId,
            UploadedAt = DateTime.UtcNow
        };
        var id = await _repo.AddAsync(attachment);
        return (true, "上传成功", id);
    }

    public async Task<List<SignFormAttachmentDto>> GetListAsync(long signFormId)
    {
        var list = await _repo.GetBySignFormIdAsync(signFormId);
        return list.Select(a => new SignFormAttachmentDto
        {
            Id = a.Id,
            SignFormId = a.SignFormId,
            FileName = a.FileName,
            FileType = a.FileType,
            FileSize = a.FileSize,
            UploadedBy = a.UploadedBy,
            UploadedAt = a.UploadedAt
        }).ToList();
    }

    public async Task<(byte[] FileData, string FileName, string FileType)?> DownloadAsync(long id)
    {
        var attachment = await _repo.GetByIdAsync(id);
        if (attachment == null) return null;
        return (attachment.FileData, attachment.FileName, attachment.FileType);
    }

    public async Task<(bool Success, string Message)> DeleteAsync(long id)
    {
        var exists = await _repo.GetByIdAsync(id);
        if (exists == null) return (false, "附件不存在");
        await _repo.DeleteAsync(id);
        return (true, "附件已删除");
    }
}
