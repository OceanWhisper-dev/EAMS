namespace EAMS2026.Domain.Entities.Oa;

/// <summary>
/// 签呈审批附件
/// </summary>
public class SignFormAttachment
{
    public long Id { get; set; }
    public long SignFormId { get; set; }
    public string FileName { get; set; } = string.Empty;
    public string FileType { get; set; } = string.Empty;
    public int FileSize { get; set; }
    public byte[] FileData { get; set; } = Array.Empty<byte>();
    public long UploadedBy { get; set; }
    public DateTime UploadedAt { get; set; } = DateTime.UtcNow;
}
