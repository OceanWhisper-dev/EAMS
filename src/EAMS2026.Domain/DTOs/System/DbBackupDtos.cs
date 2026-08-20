namespace EAMS2026.Domain.DTOs.System;

/// <summary>数据库备份配置（DB-BACKUP 定时备份设置）</summary>
public class DbBackupConfigDto
{
    /// <summary>是否启用定时备份（"true"/"false"）</summary>
    public string Enabled { get; set; } = "false";
    /// <summary>每日执行时刻（HH:mm）</summary>
    public string Time { get; set; } = "03:00";
    /// <summary>保留份数（超出清理最旧）</summary>
    public string Retention { get; set; } = "7";
    /// <summary>备份目录（空=默认，见服务端解析）</summary>
    public string Path { get; set; } = string.Empty;
    /// <summary>远程备份目录（方案 A：lxc137 上备份文件目录；空=默认 /db/backups/eams，前端可修改）</summary>
    public string RemoteDir { get; set; } = string.Empty;
    /// <summary>pg_dump 可执行文件路径（空=自动探测）</summary>
    public string PgDumpPath { get; set; } = string.Empty;
    /// <summary>上次执行时间（由服务端回填，只读展示）</summary>
    public string LastRunAt { get; set; } = string.Empty;
    /// <summary>上次执行结果（只读展示）</summary>
    public string LastResult { get; set; } = string.Empty;
}

/// <summary>数据库备份历史行（DB-BACKUP 列表）</summary>
public class DbBackupHistoryDto
{
    public long Id { get; set; }
    public string FileName { get; set; } = string.Empty;
    public long FileSize { get; set; }
    public string Status { get; set; } = "success";
    public string Message { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}

/// <summary>跨环境恢复——备份文件检查结果（pg_restore --list 解析）</summary>
public class DbBackupCheckResultDto
{
    /// <summary>检查是否通过（文件有效）</summary>
    public bool Valid { get; set; }
    public string FileName { get; set; } = string.Empty;
    public long FileSize { get; set; }
    /// <summary>对象总数</summary>
    public int TotalObjects { get; set; }
    /// <summary>表（TABLE）数</summary>
    public int Tables { get; set; }
    /// <summary>数据表（TABLE DATA）数</summary>
    public int DataTables { get; set; }
    /// <summary>序列（SEQUENCE）数</summary>
    public int Sequences { get; set; }
    /// <summary>索引（INDEX）数</summary>
    public int Indexes { get; set; }
    /// <summary>其它对象数（视图/函数/约束等）</summary>
    public int Others { get; set; }
    /// <summary>对象清单（前 N 条，供展示）</summary>
    public List<string> Objects { get; set; } = new();
}
