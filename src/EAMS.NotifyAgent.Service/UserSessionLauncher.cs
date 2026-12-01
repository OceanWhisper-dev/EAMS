using System.Runtime.InteropServices;

namespace EAMS.NotifyAgent.Service;

/// <summary>
/// 在活跃用户会话（控制台或 RDP）中启动进程——Session 0（LocalSystem 服务）拉起用户可见 GUI 的标准做法：
/// WTSEnumerateSessions 找有登录用户的会话 → WTSQueryUserToken 取用户令牌（本就是主令牌，直接用于
/// CreateProcessAsUser）→ 启动（STARTUPINFO.lpDesktop 必须指定用户桌面 winsta0\default）。
/// </summary>
internal static class UserSessionLauncher
{
    private const uint WTSActive = 0;
    private const uint WTSDisconnected = 4; // 断开的 RDP/控制台会话：用户令牌仍有效，可取
    private const uint NoSession = 0xFFFFFFFF;
    private const int MaxAllowedAccess = 0x20000;
    private const int TokenPrimary = 1;
    private const int SecurityIdentification = 1;

    private static readonly IntPtr WtsCurrentServer = IntPtr.Zero;

    /// <summary>
    /// 在合适的用户会话中启动进程。候选按 console → Active → Disconnected（均要求有用户名）排序，
    /// 逐个尝试 WTSQueryUserToken——空会话（如注销后的 console）WTSUserName 可能返回缓存旧用户名，
    /// 令牌查询（1008）才是"会话真正有用户"的最终判据。
    /// </summary>
    public static bool LaunchInActiveUserSession(string exePath, out string error)
    {
        var candidates = EnumerateUserSessions();
        if (candidates.Count == 0)
        {
            error = "无候选用户会话（用户未登录？）";
            return false;
        }

        var failures = new List<string>();
        foreach (var sid in candidates)
        {
            if (TryLaunchInSession(sid, exePath, out var err))
            {
                error = "";
                return true;
            }
            failures.Add($"会话 {sid}: {err}");
        }

        error = "候选[" + string.Join(", ", candidates) + "] 全部失败 → " + string.Join(" | ", failures);
        return false;
    }

    private static bool TryLaunchInSession(uint sessionId, string exePath, out string error)
    {
        IntPtr token = IntPtr.Zero;
        try
        {
            if (!WTSQueryUserToken(sessionId, out token))
            {
                error = $"WTSQueryUserToken 失败（Win32 错误 {Marshal.GetLastWin32Error()}）";
                return false;
            }

            // 主路径：WTSQueryUserToken 返回的即主令牌，直接用于 CreateProcessAsUser
            var directErr = TryCreateProcess(token, exePath);
            if (directErr == null)
            {
                error = "";
                return true;
            }

            // 回退：复制一份主令牌再试（官方示例做法；本机实测复制令牌反而不可用，保留作兜底）
            if (DuplicateTokenEx(token, MaxAllowedAccess, IntPtr.Zero, SecurityIdentification, TokenPrimary, out var primary))
            {
                try
                {
                    var dupErr = TryCreateProcess(primary, exePath);
                    if (dupErr == null)
                    {
                        error = "";
                        return true;
                    }
                    error = $"[直接 {directErr}] [复制 {dupErr}]";
                }
                finally { CloseHandle(primary); }
                return false;
            }

            error = $"[直接 {directErr}] DuplicateTokenEx 失败（Win32 错误 {Marshal.GetLastWin32Error()}）";
            return false;
        }
        finally
        {
            if (token != IntPtr.Zero) CloseHandle(token);
        }
    }

    /// <summary>尝试用令牌启动进程（用户环境块 + 显式 App 两个变体）；成功返回 null，否则返回失败原因</summary>
    private static string? TryCreateProcess(IntPtr token, string exePath)
    {
        var hasEnv = CreateEnvironmentBlock(out var envBlock, token, false);
        var quotedPath = "\"" + exePath + "\"";
        var attempts = new (string Name, string? App, IntPtr Env)[]
        {
            ("基础", null, IntPtr.Zero),
            ("显式App", exePath, IntPtr.Zero),
            (hasEnv ? "用户环境" : "(环境块创建失败)", exePath, envBlock)
        };
        try
        {
            var failures = new List<string>();
            foreach (var a in attempts)
            {
                var si = new StartupInfo
                {
                    cb = Marshal.SizeOf<StartupInfo>(),
                    lpDesktop = @"winsta0\default" // 必须显式指定，否则落在 Session 0 桌面
                };
                if (CreateProcessAsUser(token, a.App, quotedPath, IntPtr.Zero, IntPtr.Zero,
                        false, 0, a.Env, null, ref si, out var pi))
                {
                    CloseHandle(pi.hProcess);
                    CloseHandle(pi.hThread);
                    return null;
                }
                failures.Add($"{a.Name}: Win32 错误 {Marshal.GetLastWin32Error()}");
            }
            return string.Join(" | ", failures);
        }
        finally
        {
            if (envBlock != IntPtr.Zero) DestroyEnvironmentBlock(envBlock);
        }
    }

    /// <summary>枚举候选会话：console → Active → Disconnected，均要求 WTSUserName 非空（含缓存旧名，由令牌查询兜底判真）</summary>
    private static List<uint> EnumerateUserSessions()
    {
        var ordered = new List<uint>();
        IntPtr pSessions = IntPtr.Zero;
        try
        {
            if (!WTSEnumerateSessions(WtsCurrentServer, 0, 1, out pSessions, out var count))
                return ordered;

            var entrySize = Marshal.SizeOf<WtsSessionInfoW>();
            var all = new List<WtsSessionInfoW>(count);
            for (var i = 0; i < count; i++)
                all.Add(Marshal.PtrToStructure<WtsSessionInfoW>(pSessions + i * entrySize));

            var consoleId = WTSGetActiveConsoleSessionId();
            void Add(uint sid)
            {
                if (sid != NoSession && !ordered.Contains(sid) && !string.IsNullOrEmpty(QuerySessionUserName(sid)))
                    ordered.Add(sid);
            }

            foreach (var s in all.Where(s => s.SessionId == consoleId)) Add(s.SessionId);
            foreach (var s in all.Where(s => s.State == WTSActive)) Add(s.SessionId);
            foreach (var s in all.Where(s => s.State == WTSDisconnected)) Add(s.SessionId);
            return ordered;
        }
        finally
        {
            if (pSessions != IntPtr.Zero) WTSFreeMemory(pSessions);
        }
    }

    private static string QuerySessionUserName(uint sessionId)
    {
        if (!WTSQuerySessionInformation(WtsCurrentServer, sessionId, WtsInfoClass.WtsUserName, out var p, out _))
            return "";
        try { return Marshal.PtrToStringUni(p) ?? ""; }
        finally { if (p != IntPtr.Zero) WTSFreeMemory(p); }
    }

    // ---------- Win32 声明 ----------

    // WTS_INFO_CLASS（wtsapi32.h）：WTSUserName=5、WTSConnectState=8（0 起：InitialProgram/Application/WorkingDir/OEMId/SessionId/UserName/WinStation/Domain/ConnectState）
    private enum WtsInfoClass
    {
        WtsUserName = 5,
        WtsConnectState = 8
    }

    // WTS_SESSION_INFOW（wtsapi32.h，x64 24 字节）：字段顺序为 SessionId → pWinStationName → State
    [StructLayout(LayoutKind.Sequential)]
    private struct WtsSessionInfoW
    {
        public uint SessionId;
        public IntPtr pWinStationName; // 字符串指针，本处不取用
        public uint State;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    private struct StartupInfo
    {
        public int cb;
        public IntPtr Reserved;
        public string? lpDesktop;
        public string? lpTitle;
        public int dwX;
        public int dwY;
        public int dwXSize;
        public int dwYSize;
        public int dwXCountChars;
        public int dwYCountChars;
        public int dwFillAttribute;
        public int dwFlags;
        public short wShowWindow;
        public short cbReserved2;
        public IntPtr lpReserved2;
        public IntPtr hStdInput;
        public IntPtr hStdOutput;
        public IntPtr hStdError;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct ProcessInformation
    {
        public IntPtr hProcess;
        public IntPtr hThread;
        public int dwProcessId;
        public int dwThreadId;
    }

    [DllImport("wtsapi32.dll", EntryPoint = "WTSEnumerateSessionsW", CharSet = CharSet.Unicode)]
    private static extern bool WTSEnumerateSessions(IntPtr server, int reserved, int version, out IntPtr pSessionInfo, out int pCount);

    [DllImport("wtsapi32.dll", EntryPoint = "WTSQuerySessionInformationW", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern bool WTSQuerySessionInformation(IntPtr server, uint sessionId, WtsInfoClass infoClass, out IntPtr pInfo, out int pBytesReturned);

    [DllImport("wtsapi32.dll")]
    private static extern void WTSFreeMemory(IntPtr pMemory);

    [DllImport("wtsapi32.dll", SetLastError = true)]
    private static extern bool WTSQueryUserToken(uint sessionId, out IntPtr phToken);

    [DllImport("advapi32.dll", SetLastError = true)]
    private static extern bool DuplicateTokenEx(IntPtr hExistingToken, int dwDesiredAccess, IntPtr lpTokenAttributes, int ImpersonationLevel, int TokenType, out IntPtr phNewToken);

    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern bool CreateProcessAsUser(IntPtr hToken, string? lpApplicationName, string? lpCommandLine,
        IntPtr lpProcessAttributes, IntPtr lpThreadAttributes, bool bInheritHandles, uint dwCreationFlags,
        IntPtr lpEnvironment, string? lpCurrentDirectory, ref StartupInfo lpStartupInfo, out ProcessInformation lpProcessInformation);

    [DllImport("kernel32.dll")]
    private static extern uint WTSGetActiveConsoleSessionId();

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool CloseHandle(IntPtr hObject);

    [DllImport("userenv.dll", SetLastError = true)]
    private static extern bool CreateEnvironmentBlock(out IntPtr lpEnvironment, IntPtr hToken, bool bInherit);

    [DllImport("userenv.dll", SetLastError = true)]
    private static extern bool DestroyEnvironmentBlock(IntPtr lpEnvironment);
}
