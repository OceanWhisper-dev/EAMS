' ================================================================
' modLogin.bas — EAMS2026 登录与限时免登（方案 A）
' 说明：管理 AuthToken（modApi 使用）、登录状态、Windows 凭据管理器存取。
' 依赖：modApi（ApiBaseUrl / AuthToken / AuthUser / ApiLogin / LastError）
' 使用：Workbook_Open 调 EnsureLogin；API 401 后调 ReLogin。
' 凭据：cmdkey 写 Windows 凭据管理器（当前 Windows 用户隔离），
'       每次打开用存储凭据重新登录换取新 JWT（token 有效期 480min）。
' ================================================================
Option Explicit

Private Const CRED_TARGET As String = "EAMS2026"
Private Const TOKEN_TTL_MIN As Long = 480      ' 与后端 Jwt:ExpirationMinutes 对齐
Private lastLoginAt As Date   ' 本会话最近登录时刻（内存，解决属性未创建时免登失效）
Private LoginFormLoaded As Boolean

' ================================================================
' 一、主入口：确保已登录
' 返回 True=已就绪；False=用户取消或登录失败（LastError 有原因）
' ================================================================
Public Function EnsureLogin() As Boolean
    EnsureLogin = False
    ' 1. 已有有效 token 且未过期 → 直接通过
    If IsTokenValid() Then
        EnsureLogin = True
        Exit Function
    End If

    ' 2. 尝试用凭据管理器中的账号免登
    If TryAutoLogin() Then
        EnsureLogin = True
        Exit Function
    End If

    ' 3. 弹登录框（用户输入）
    EnsureLogin = ShowLoginForm()
End Function

' ================================================================
' 二、token 有效性
' ================================================================
Private Function IsTokenValid() As Boolean
    If Len(AuthToken) = 0 Then Exit Function
    ' 本会话内存时间优先；未记录则读文档属性（跨会话持久）
    Dim t As Date
    If lastLoginAt > 0 Then
        t = lastLoginAt
    Else
        t = GetTokenTime()
    End If
    If t = 0 Then Exit Function
    IsTokenValid = (DateDiff("n", t, Now) < TOKEN_TTL_MIN)
End Function

' token 时间存自定义文档属性（工作簿级，不落盘明文）
Private Function GetTokenTime() As Date
    On Error Resume Next
    GetTokenTime = ThisWorkbook.CustomDocumentProperties("eamsTokenTime").Value
    On Error GoTo 0
End Function
Private Sub SetTokenTime(ByVal v As Date)
    On Error GoTo ErrHandler
    Dim props As Object
    Set props = ThisWorkbook.CustomDocumentProperties
    Dim i As Long, found As Boolean
    found = False
    For i = 1 To props.Count
        If props(i).Name = "eamsTokenTime" Then
            props(i).Value = v
            found = True
            Exit For
        End If
    Next i
    If Not found Then
        props.Add "eamsTokenTime", False, msoPropertyTypeDate, v
    End If
    Exit Sub
ErrHandler:
    On Error GoTo 0
End Sub

' ================================================================
' 三、凭据管理器（cmdkey + PowerShell 读写）
' ================================================================

' 尝试用存储凭据自动登录
Private Function TryAutoLogin() As Boolean
    TryAutoLogin = False
    Dim u As String, p As String
    If Not ReadCredential(u, p) Then Exit Function
    If Len(u) = 0 Or Len(p) = 0 Then Exit Function
    If ApiLogin(u, p) Then
        lastLoginAt = Now
        SetTokenTime Now
        TryAutoLogin = True
    End If
End Function

' 写入凭据（登录框勾选"记住"时调用）
Public Sub SaveCredential(ByVal username As String, ByVal password As String)
    ' 用 CredWrite P/Invoke 写 Windows 凭据管理器：
    ' 避免 cmdkey 经 cmd /c 解析（密码含 & | < > ^ 会被当成命令执行=命令注入，且密码暴露在进程命令行）。
    On Error Resume Next
    Dim psFile As String
    psFile = Environ("TEMP") & "\eams_credwrite_" & Format(Now, "yyyymmddhhmmss") & Int(Rnd * 1000) & ".ps1"
    If WriteCredWriteScript(psFile, username, password) Then
        RunPowerShellFile psFile
        ' 执行后立即删除（含密文 ps1）；删除失败时保留现场便于排查
        Kill psFile
        If Dir(psFile) <> "" Then Debug.Print "[CredWrite] 临时脚本删除失败: " & psFile
    End If
    On Error GoTo 0
End Sub

' 读取凭据（返回用户名/密码）——直接走 CredRead（P/Invoke）
Public Function ReadCredential(ByRef username As String, ByRef password As String) As Boolean
    ReadCredential = False
    On Error Resume Next
    ReadCredential = ReadCredentialViaCredMan(username, password)
    On Error GoTo 0
End Function

' 通过 CredRead（P/Invoke）读取凭据 —— 需要同会话用户。若失败返回 False。
' 说明：PowerShell 脚本写入临时 .ps1 文件执行，避开 VBA 内联引号转义。
Private Function ReadCredentialViaCredMan(ByRef username As String, ByRef password As String) As Boolean
    ReadCredentialViaCredMan = False
    On Error Resume Next
    Dim psFile As String
    psFile = Environ("TEMP") & "\eams_credread_" & Format(Now, "yyyymmddhhmmss") & Int(Rnd * 1000) & ".ps1"
    If Not WriteCredReadScript(psFile) Then Exit Function
    Dim out As String
    out = RunPowerShellFile(psFile)
    Dim u As String, p As String
    If ParseCredOut(out, "EAMS_U=", u) And ParseCredOut(out, "EAMS_P=", p) Then
        username = u
        password = p
        ReadCredentialViaCredMan = True
    End If
    On Error Resume Next
    Kill psFile
    On Error GoTo 0
End Function

' 写 CredRead PowerShell 脚本到临时文件（C# 内联调用 Advapi32）
Private Function WriteCredReadScript(ByVal psFile As String) As Boolean
    WriteCredReadScript = False
    On Error GoTo ErrHandler
    Dim fso As Object, ts As Object
    Set fso = CreateObject("Scripting.FileSystemObject")
    Set ts = fso.CreateTextFile(psFile, True, True)
    ts.WriteLine "Add-Type -TypeDefinition @'"
    ts.WriteLine "using System;"
    ts.WriteLine "using System.Runtime.InteropServices;"
    ts.WriteLine "using System.Text;"
    ts.WriteLine "public struct CREDENTIAL {"
    ts.WriteLine "  public int Flags;"
    ts.WriteLine "  public int Type;"
    ts.WriteLine "  public IntPtr TargetName;"
    ts.WriteLine "  public IntPtr Comment;"
    ts.WriteLine "  public long LastWritten;   // FILETIME（两 DWORD）"
    ts.WriteLine "  public int CredentialBlobSize;"
    ts.WriteLine "  public IntPtr CredentialBlob;"
    ts.WriteLine "  public int Persist;"
    ts.WriteLine "  public int AttributeCount;"
    ts.WriteLine "  public IntPtr Attributes;"
    ts.WriteLine "  public IntPtr TargetAlias;"
    ts.WriteLine "  public IntPtr UserName;"
    ts.WriteLine "}"
    ts.WriteLine "public class Cred {"
    ts.WriteLine "  [DllImport(""Advapi32.dll"", SetLastError=true)]"
    ts.WriteLine "  public static extern bool CredRead(string target, int type, int flags, out IntPtr credential);"
    ts.WriteLine "}"
    ts.WriteLine "'@"
    ts.WriteLine "$h = [IntPtr]::Zero"
    ts.WriteLine "$ok = [Cred]::CredRead('" & CRED_TARGET & "', 1, 0, [ref]$h)"
    ts.WriteLine "if ($ok) {"
    ts.WriteLine "  $c = [System.Runtime.InteropServices.Marshal]::PtrToStructure($h, [type][Credential])"
    ts.WriteLine "  $u = [System.Runtime.InteropServices.Marshal]::PtrToStringUni($c.UserName)"
    ts.WriteLine "  $n = $c.CredentialBlobSize"
    ts.WriteLine "  $b = New-Object byte[] $n"
    ts.WriteLine "  [System.Runtime.InteropServices.Marshal]::Copy($c.CredentialBlob, $b, 0, $n)"
    ts.WriteLine "  $p = [System.Text.Encoding]::Unicode.GetString($b)"
    ts.WriteLine "  Write-Output ""EAMS_U=$u"""
    ts.WriteLine "  Write-Output ""EAMS_P=$p"""
    ts.WriteLine "  [System.Runtime.InteropServices.Marshal]::FreeCoTaskMem($h)"
    ts.WriteLine "}"
    ts.Close
    WriteCredReadScript = True
    Exit Function
ErrHandler:
    WriteCredReadScript = False
End Function

' 写 CredWrite PowerShell 脚本到临时文件（对称实现，取代 cmdkey）
Private Function WriteCredWriteScript(ByVal psFile As String, ByVal username As String, ByVal password As String) As Boolean
    WriteCredWriteScript = False
    On Error GoTo ErrHandler
    Dim fso As Object, ts As Object
    Set fso = CreateObject("Scripting.FileSystemObject")
    Set ts = fso.CreateTextFile(psFile, True, True)
    ts.WriteLine "Add-Type -TypeDefinition @'"
    ts.WriteLine "using System;"
    ts.WriteLine "using System.Runtime.InteropServices;"
    ts.WriteLine "using System.Text;"
    ts.WriteLine "public struct CREDENTIAL {"
    ts.WriteLine "  public int Flags;"
    ts.WriteLine "  public int Type;"
    ts.WriteLine "  public IntPtr TargetName;"
    ts.WriteLine "  public IntPtr Comment;"
    ts.WriteLine "  public long LastWritten;   // FILETIME（两 DWORD）"
    ts.WriteLine "  public int CredentialBlobSize;"
    ts.WriteLine "  public IntPtr CredentialBlob;"
    ts.WriteLine "  public int Persist;"
    ts.WriteLine "  public int AttributeCount;"
    ts.WriteLine "  public IntPtr Attributes;"
    ts.WriteLine "  public IntPtr TargetAlias;"
    ts.WriteLine "  public IntPtr UserName;"
    ts.WriteLine "}"
    ts.WriteLine "public class Cred {"
    ts.WriteLine "  [DllImport(""Advapi32.dll"", SetLastError=true)]"
    ts.WriteLine "  public static extern bool CredWrite(ref CREDENTIAL credential, uint flags);"
    ts.WriteLine "}"
    ts.WriteLine "'@"
    ts.WriteLine "$target = '" & CRED_TARGET & "'"
    ts.WriteLine "$user = '" & PSQuote(username) & "'"
    ts.WriteLine "$pass = '" & PSQuote(password) & "'"
    ts.WriteLine "$c = New-Object Credential"
    ts.WriteLine "$c.Type = 1"
    ts.WriteLine "$c.TargetName = [System.Runtime.InteropServices.Marshal]::StringToCoTaskMemUni($target)"
    ts.WriteLine "$c.UserName = [System.Runtime.InteropServices.Marshal]::StringToCoTaskMemUni($user)"
    ts.WriteLine "$bytes = [System.Text.Encoding]::Unicode.GetBytes($pass)"
    ts.WriteLine "$c.CredentialBlobSize = $bytes.Length"
    ts.WriteLine "$c.CredentialBlob = [System.Runtime.InteropServices.Marshal]::AllocHGlobal($bytes.Length)"
    ts.WriteLine "[System.Runtime.InteropServices.Marshal]::Copy($bytes, 0, $c.CredentialBlob, $bytes.Length)"
    ts.WriteLine "$ok = [Cred]::CredWrite([ref]$c, 0)"
    ts.WriteLine "[System.Runtime.InteropServices.Marshal]::FreeCoTaskMem($c.TargetName)"
    ts.WriteLine "[System.Runtime.InteropServices.Marshal]::FreeCoTaskMem($c.UserName)"
    ts.WriteLine "[System.Runtime.InteropServices.Marshal]::FreeCoTaskMem($c.CredentialBlob)"
    ts.WriteLine "if (-not $ok) { Write-Output (""CredWrite failed: "" + [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()) }"
    ts.Close
    WriteCredWriteScript = True
    Exit Function
ErrHandler:
    WriteCredWriteScript = False
End Function

' PowerShell 单引号字符串内转义（'' = 一个字面单引号）
Private Function PSQuote(ByVal s As String) As String
    PSQuote = Replace(s, "'", "''")
End Function

' 删除凭据（登出时）
Public Sub DeleteCredential()
    On Error Resume Next
    Shell "cmd /c cmdkey /delete:" & CRED_TARGET, vbHide
    On Error GoTo 0
End Sub

' ================================================================
' 四、登录框
' ================================================================
Public Function ShowLoginForm() As Boolean
    ShowLoginForm = False
    Dim frm As Object
    On Error GoTo ErrHandler
    Set frm = frmLogin
    frm.txtUser = ""
    frm.txtPass = ""
    frm.chkRemember = True
    frm.Show vbModal
    ShowLoginForm = frm.Tag = "OK"
    Exit Function
ErrHandler:
    ' 表单模块未加载时给出明确提示
    MsgBox "登录表单未安装，请导入 frmLogin.frm。", vbExclamation
    ShowLoginForm = False
End Function

' 登录框确认回调（frmLogin 调用）
Public Function DoLogin(ByVal username As String, ByVal password As String, ByVal remember As Boolean) As Boolean
    DoLogin = False
    If Len(username) = 0 Or Len(password) = 0 Then
        MsgBox "请输入用户名和密码", vbExclamation
        Exit Function
    End If
    If ApiLogin(username, password) Then
        lastLoginAt = Now
        SetTokenTime Now
        If remember Then SaveCredential username, password
        DoLogin = True
    Else
        If LastError = "401" Then
            MsgBox "用户名或密码错误", vbExclamation
        Else
            MsgBox "登录失败：" & LastError, vbExclamation
        End If
    End If
End Function

' ================================================================
' 五、辅助
' ================================================================
Private Function QuoteArg(ByVal s As String) As String
    QuoteArg = """" & Replace(s, """", """""") & """"
End Function

' 执行 PowerShell 内联命令（返回标准输出）
Private Function RunPowerShell(ByVal ps As String) As String
    On Error GoTo ErrHandler
    Dim wsh As Object
    Set wsh = CreateObject("WScript.Shell")
    Dim f As String, out As String
    f = Environ("TEMP") & "\eams_ps_" & Format(Now, "yyyymmddhhmmss") & ".tmp"
    wsh.Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -Command """ & ps & """ > """ & f & """ 2>&1", 0, True
    Dim fso As Object
    Set fso = CreateObject("Scripting.FileSystemObject")
    If fso.FileExists(f) Then
        out = fso.OpenTextFile(f, 1).ReadAll
        fso.DeleteFile f
    End If
    RunPowerShell = out
    Exit Function
ErrHandler:
    RunPowerShell = ""
End Function

' 执行 PowerShell .ps1 文件（返回标准输出）
Private Function RunPowerShellFile(ByVal psFile As String) As String
    On Error GoTo ErrHandler
    Dim wsh As Object
    Set wsh = CreateObject("WScript.Shell")
    Dim f As String, out As String
    f = Environ("TEMP") & "\eams_ps_" & Format(Now, "yyyymmddhhmmss") & ".tmp"
    wsh.Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File """ & psFile & """ > """ & f & """ 2>&1", 0, True
    Dim fso As Object
    Set fso = CreateObject("Scripting.FileSystemObject")
    If fso.FileExists(f) Then
        out = fso.OpenTextFile(f, 1).ReadAll
        fso.DeleteFile f
    End If
    RunPowerShellFile = out
    Exit Function
ErrHandler:
    RunPowerShellFile = ""
End Function

Private Function ParseCredOut(ByVal out As String, ByVal prefix As String, ByRef value As String) As Boolean
    ParseCredOut = False
    Dim pos As Long
    pos = InStr(out, prefix)
    If pos = 0 Then Exit Function
    Dim lineEnd As Long
    lineEnd = InStr(pos + Len(prefix), out, vbCrLf)
    If lineEnd = 0 Then lineEnd = Len(out) + 1
    value = Mid(out, pos + Len(prefix), lineEnd - pos - Len(prefix))
    value = Trim(Replace(value, vbCr, ""))
    ParseCredOut = True
End Function
