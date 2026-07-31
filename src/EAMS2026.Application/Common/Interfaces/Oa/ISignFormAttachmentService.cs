using EAMS2026.Domain.DTOs.Oa;

namespace EAMS2026.Application.Common.Interfaces.Oa;

public interface ISignFormAttachmentService
{
    Task<(bool Success, string Message, long Id)> UploadAsync(long signFormId, string fileName, string fileType, byte[] fileData, long userId);
    Task<List<SignFormAttachmentDto>> GetListAsync(long signFormId);
    Task<(byte[] FileData, string FileName, string FileType)?> DownloadAsync(long id);
    Task<(bool Success, string Message)> DeleteAsync(long id);
}
