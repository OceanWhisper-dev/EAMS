namespace EAMS2026.Domain.DTOs.Oa;

public class SignFormAttachmentDto
{
    public long Id { get; set; }
    public long SignFormId { get; set; }
    public string FileName { get; set; } = string.Empty;
    public string FileType { get; set; } = string.Empty;
    public int FileSize { get; set; }
    public long UploadedBy { get; set; }
    public DateTime UploadedAt { get; set; }
}
