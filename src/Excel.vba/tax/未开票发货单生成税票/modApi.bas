' ================================================================
' modApi.bas — EAMS2026 未开票发货单 API 封装层（方案 A）
' 说明：VBA 通过 WinHttp 调 EAMS API，替代原 ADODB 直连 U8。
' 依赖：modLogin（ApiBaseUrl / AuthToken / EnsureLogin 由 modLogin 维护）
' 使用顺序：EnsureLogin → ApiQueryDispatch → （勾选）→ ApiCreateBatch
'           → ApiGenerate → （可选）ApiGetBatch / ApiExport
' 兼容：Excel 2007+ / Windows（WinHttp 组件）
' ================================================================
Option Explicit

' ---- JSON 引号常量 ----
Public Const JQ As String = """"   ' 一个双引号字符（Public：modDispatch 跨模块复用）
Private Const REQUEST_TIMEOUT_MS As Long = 60000  ' 60s：分页查询/导出大文件可能较慢
Private jsonRe As Object   ' 复用的 VBScript.RegExp（避免每条记录重新 CreateObject）

' ---- 全局状态（由 modLogin 初始化/维护） ----
Public ApiBaseUrl As String      ' 如 http://192.168.101.32:8080/api
Public AuthToken As String       ' 登录后 JWT（Bearer）
Public AuthUser As String        ' 当前登录用户名
Public LastError As String       ' 最近一次 API 调用的错误信息

' ================================================================
' 一、HTTP 请求封装（WinHttp）
' ================================================================
Private Function HttpRequest(ByVal Method As String, ByVal Url As String, _
    Optional ByVal Body As String = "", Optional ByVal UseAuth As Boolean = True) As String
    On Error GoTo ErrHandler
    Dim http As Object
    Set http = CreateObject("WinHttp.WinHttpRequest.5.1")
    ' 防回归：Open 第三参必须为 True（异步）——改回 False 同步会导致 Excel 等待期间"未响应"
    http.Open Method, Url, True
    http.SetTimeouts REQUEST_TIMEOUT_MS, REQUEST_TIMEOUT_MS, REQUEST_TIMEOUT_MS, REQUEST_TIMEOUT_MS
    http.SetRequestHeader "Content-Type", "application/json"
    http.SetRequestHeader "Accept", "application/json"
    If UseAuth And Len(AuthToken) > 0 Then
        http.SetRequestHeader "Authorization", "Bearer " & AuthToken
    End If
    If Len(Body) > 0 Then http.Send Body Else http.Send
    ' 异步轮询等待完成：DoEvents 让 Excel 界面保持响应，避免同步阻塞显示"未响应"
    ' 防回归：WinHttpRequest 没有 ReadyState 属性（那是 XMLHTTP 的）；轮询必须用
    ' WaitForResponse(0)，曾误用 http.ReadyState 导致 438"对象不支持该属性或方法"。
    Dim startT As Double
    startT = Timer
    ' WaitForResponse(0)：非阻塞轮询（WinHttp 无 ReadyState 属性，社区验证的异步轮询方式）
    Do While Not http.WaitForResponse(0)
        DoEvents
        If Timer - startT > REQUEST_TIMEOUT_MS / 1000 Then
            On Error Resume Next
            http.Abort
            On Error GoTo ErrHandler
            LastError = "HTTP 超时（" & REQUEST_TIMEOUT_MS / 1000 & "s）"
            HttpRequest = ""
            Exit Function
        End If
    Loop
    If http.Status = 401 Then LastError = "401": HttpRequest = "": Exit Function
    If http.Status < 200 Or http.Status >= 300 Then
        LastError = "HTTP " & http.Status & "：" & Left(http.ResponseText, 200)
        HttpRequest = "": Exit Function
    End If
    HttpRequest = http.ResponseText
    Exit Function
ErrHandler:
    LastError = "网络错误：" & Err.Description
    HttpRequest = ""
End Function

' ================================================================
' 二、轻量 JSON 解析（本模板字段固定，无需第三方库）
' ================================================================

' 取 JSON 对象中指定键的原始值文本（不带引号）。找不到返回空串。
Private Function JsonGetValue(ByVal json As String, ByVal key As String) As String
    Dim re As Object, m As Object
    Set re = CreateObject("VBScript.RegExp")
    re.Global = False
    re.IgnoreCase = False
    re.Pattern = JQ & key & JQ & "\s*:\s*(" & JQ & "([^" & JQ & "\\]|\\.)*" & JQ & "|[0-9.\-+eE]+|true|false|null)"
    If re.Test(json) Then
        Set m = re.Execute(json)(0)
        JsonGetValue = m.SubMatches(0)
    End If
End Function

' 键值为字符串时去引号（含转义还原）。
Private Function JsonGetString(ByVal json As String, ByVal key As String) As String
    Dim v As String
    v = JsonGetValue(json, key)
    If Len(v) >= 2 And Left(v, 1) = """" And Right(v, 1) = """" Then
        v = Mid(v, 2, Len(v) - 2)
        v = Replace(v, "\""", """")
        v = Replace(v, "\\", "\")
        v = Replace(v, "\/", "/")
    End If
    JsonGetString = v
End Function

' 键值为数字/布尔时转成字符串（null 或缺失返回空串）。
Private Function JsonGetRaw(ByVal json As String, ByVal key As String) As String
    JsonGetRaw = JsonGetValue(json, key)
End Function

' 取 JSON 中指定键的数组文本（含方括号，如 [ {...},{...} ]）。找不到返回 ""。
Private Function JsonGetArrayText(ByVal json As String, ByVal key As String) As String
    ' 用正则找 "key":\[（允许冒号后有空白），兼容 "items": [ {...} ]
    Dim re As Object, m As Object
    Set re = CreateObject("VBScript.RegExp")
    re.Global = False
    re.IgnoreCase = False
    re.Pattern = JQ & key & JQ & "\s*:\s*\["
    If Not re.Test(json) Then Exit Function
    Set m = re.Execute(json)(0)
    Dim bracketPos As Long
    ' FirstIndex 是 0-based，Mid 是 1-based，故 +1
    bracketPos = m.FirstIndex + m.Length
    Dim depth As Long, i As Long, isInQuote As Boolean, ch As String
    ' 从 [ 开始配对扫描
    depth = 0
    isInQuote = False
    For i = bracketPos To Len(json)
        ch = Mid(json, i, 1)
        If isInQuote Then
            If ch = "\" Then
                i = i + 1
            ElseIf ch = """" Then
                isInQuote = False
            End If
        Else
            If ch = """" Then
                isInQuote = True
            ElseIf ch = "[" Or ch = "{" Then
                depth = depth + 1
            ElseIf ch = "]" Or ch = "}" Then
                depth = depth - 1
                If depth = 0 Then
                    JsonGetArrayText = Mid(json, bracketPos, i - bracketPos + 1)
                    Exit Function
                End If
            End If
        End If
    Next i
End Function

' 将数组文本按顶层逗号拆成对象数组（返回 String 集合，每个元素是一个 {...} 对象文本）。
Private Function JsonSplitObjects(ByVal arrText As String) As Collection
    Set JsonSplitObjects = New Collection
    If Len(arrText) < 2 Then Exit Function
    ' 用 InStr 定位 {} 边界切块，替代逐字符扫描（1.5MB 场景提速明显）
    Dim inner As String
    inner = Mid(arrText, 2, Len(arrText) - 2)   ' 去外层 []
    Dim pos As Long, objStart As Long, depth As Long, i As Long, ch As String
    pos = 1
    Do While pos <= Len(inner)
        ' 跳过空白
        Do While pos <= Len(inner) And Mid(inner, pos, 1) = " "
            pos = pos + 1
        Loop
        If pos > Len(inner) Then Exit Do
        objStart = pos
        If Mid(inner, pos, 1) = "{" Or Mid(inner, pos, 1) = "[" Then
            ' 找匹配的闭合括号
            depth = 0
            i = pos
            Do While i <= Len(inner)
                ch = Mid(inner, i, 1)
                If ch = JQ Then
                    ' 跳过字符串内容（含转义 \\）
                    i = i + 1
                    Do While i <= Len(inner)
                        If Mid(inner, i, 1) = "\" Then
                            i = i + 2
                        ElseIf Mid(inner, i, 1) = JQ Then
                            i = i + 1
                            Exit Do
                        Else
                            i = i + 1
                        End If
                    Loop
                ElseIf ch = "{" Or ch = "[" Then
                    depth = depth + 1
                    i = i + 1
                ElseIf ch = "}" Or ch = "]" Then
                    depth = depth - 1
                    i = i + 1
                    If depth = 0 Then
                        JsonSplitObjects.Add Mid(inner, objStart, i - objStart)
                        pos = i
                        Exit Do
                    End If
                Else
                    i = i + 1
                End If
            Loop
            pos = i
        ElseIf Mid(inner, pos, 1) = "," Then
            ' 跳过对象之间的逗号分隔符
            pos = pos + 1
        Else
            ' 标量元素，取到逗号
            i = pos
            Do While i <= Len(inner) And Mid(inner, i, 1) <> ","
                i = i + 1
            Loop
            JsonSplitObjects.Add Mid(inner, objStart, i - objStart)
            pos = i + 1
        End If
    Loop
End Function

' ================================================================
' 三、API 封装函数（与 EAMS 后端核对一致）
' ================================================================

' 1. 登录：POST /api/auth/login  → data.Token
Public Function ApiLogin(ByVal username As String, ByVal password As String) As Boolean
    ApiLogin = False
    LastError = ""
    Dim body As String, resp As String, token As String
    body = "{" & JQ & "username" & JQ & ":" & JQ & JsonEscape(username) & JQ & "," & JQ & "password" & JQ & ":" & JQ & JsonEscape(password) & JQ & "}"
    resp = HttpRequest("POST", ApiBaseUrl & "/auth/login", body, False)
    If Len(resp) = 0 Then Exit Function
    If LCase(JsonGetString(resp, "success")) <> "true" Then
        LastError = JsonGetString(resp, "message")
        If Len(LastError) = 0 Then LastError = "登录失败"
        Exit Function
    End If
    token = JsonGetString(resp, "token")
    If Len(token) = 0 Then
        LastError = "登录响应缺少 token"
        Exit Function
    End If
    AuthToken = token
    AuthUser = username
    ApiLogin = True
End Function

' 2. 查询未开票发货单：GET /api/erp/tax-invoice/batch/dispatch
Public Function ApiQueryDispatch(ByVal dateFrom As String, ByVal dateTo As String) As Collection
    ' 注意：函数体内一律用局部变量 result 承载集合，避免对函数名的表达式引用
    ' （VBA 中函数名在表达式中会出现递归调用 -> 栈溢出）
    Dim result As Collection
    Set result = Nothing
    LastError = ""
    Dim page As Long, pageSize As Long
    page = 1
    pageSize = 10000
    Dim finished As Boolean
    finished = False

    Do While Not finished
        Dim url As String, resp As String, arrText As String
        url = ApiBaseUrl & "/erp/tax-invoice/batch/dispatch?page=" & page & "&pageSize=" & pageSize
        If Len(dateFrom) > 0 Then url = url & "&dateFrom=" & dateFrom
        If Len(dateTo) > 0 Then url = url & "&dateTo=" & dateTo

        Debug.Print Format(Now, "hh:mm:ss") & "[ApiQueryDispatch] Requesting: " & url
        Application.StatusBar = "正在连接 EAMS 服务器拉取未开票发货单...（第 " & page & " 页）"
        resp = HttpRequest("GET", url)
        DoEvents

        If Len(resp) = 0 Then
            Debug.Print Format(Now, "hh:mm:ss") & "[ApiQueryDispatch] resp 为空退出，LastError=" & LastError
            Application.StatusBar = False
            Exit Function
        End If

        If LCase(JsonGetString(resp, "success")) <> "true" Then
            LastError = JsonGetString(resp, "message")
            Debug.Print Format(Now, "hh:mm:ss") & "[ApiQueryDispatch] Parse error: " & LastError
            Application.StatusBar = False
            Exit Function
        End If

        arrText = JsonGetArrayText(resp, "items")
        Debug.Print Format(Now, "hh:mm:ss") & "[ApiQueryDispatch] Page " & page & " arrText length: " & Len(arrText)

        If Len(arrText) = 0 Then
            ' 空页 -> 结束
            finished = True
        Else
            Dim pageItems As Collection
            Set pageItems = JsonSplitObjects(arrText)
            If result Is Nothing Then Set result = New Collection
            Dim obj As Variant
            For Each obj In pageItems
                result.Add obj
            Next obj
            Debug.Print Format(Now, "hh:mm:ss") & "[ApiQueryDispatch] Page " & page & " parsed: " & pageItems.Count
            If pageItems.Count < pageSize Then
                finished = True          ' 未满一页 -> 无更多数据
            Else
                page = page + 1
                If page > 100 Then finished = True   ' 安全上限，防死循环
            End If
        End If
    Loop

    If result Is Nothing Then Set result = New Collection
    Debug.Print Format(Now, "hh:mm:ss") & "[ApiQueryDispatch] Parsed count: " & result.Count
    If result.Count > 0 Then
        Debug.Print Format(Now, "hh:mm:ss") & "[ApiQueryDispatch] First obj left 200: " & Left(CStr(result(1)), 200)
    End If
    Application.StatusBar = False
    Set ApiQueryDispatch = result
End Function

' 3. 创建批次：POST /api/erp/tax-invoice/batch → data.batchId
Public Function ApiCreateBatch(ByVal dateFrom As String, ByVal dateTo As String, ByVal itemsJson As String) As Long
    ApiCreateBatch = 0
    LastError = ""
    Dim body As String, resp As String
    body = "{" & JQ & "dateFrom" & JQ & ":" & JQ & JsonEscape(dateFrom) & JQ & "," & JQ & "dateTo" & JQ & ":" & JQ & JsonEscape(dateTo) & JQ & "," & JQ & "items" & JQ & ":" & itemsJson & "}"
    resp = HttpRequest("POST", ApiBaseUrl & "/erp/tax-invoice/batch", body)
    If Len(resp) = 0 Then Exit Function
    If LCase(JsonGetString(resp, "success")) <> "true" Then
        LastError = JsonGetString(resp, "message")
        Exit Function
    End If
    ApiCreateBatch = CLng(JsonGetRaw(resp, "batchId"))
End Function

' 4. 生成：POST /api/erp/tax-invoice/batch/{id}/generate
Public Function ApiGenerate(ByVal batchId As Long) As Boolean
    ApiGenerate = False
    LastError = ""
    Dim resp As String
    resp = HttpRequest("POST", ApiBaseUrl & "/erp/tax-invoice/batch/" & batchId & "/generate")
    If Len(resp) = 0 Then Exit Function
    If LCase(JsonGetString(resp, "success")) <> "true" Then
        LastError = JsonGetString(resp, "message")
        Exit Function
    End If
    ApiGenerate = True
End Function

' 5. 批次详情：GET /api/erp/tax-invoice/batch/{id}
Public Function ApiGetBatch(ByVal batchId As Long) As String
    LastError = ""
    ApiGetBatch = HttpRequest("GET", ApiBaseUrl & "/erp/tax-invoice/batch/" & batchId)
End Function

' 6. 导出：POST /api/erp/tax-invoice/batch/{id}/export → 文件流
Public Function ApiExport(ByVal batchId As Long, ByVal templateId As Long, ByVal savePath As String) As String
    ApiExport = ""
    LastError = ""
    On Error GoTo ErrHandler
    Dim http As Object
    Set http = CreateObject("WinHttp.WinHttpRequest.5.1")
    ' 防回归：Open 第三参必须为 True（异步）——改回 False 同步会导致 Excel 等待期间"未响应"
    http.Open "POST", ApiBaseUrl & "/erp/tax-invoice/batch/" & batchId & "/export?templateId=" & templateId, True
    http.SetTimeouts REQUEST_TIMEOUT_MS, REQUEST_TIMEOUT_MS, REQUEST_TIMEOUT_MS, REQUEST_TIMEOUT_MS
    http.SetRequestHeader "Accept", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    If Len(AuthToken) > 0 Then http.SetRequestHeader "Authorization", "Bearer " & AuthToken
    http.Send
    ' 异步轮询等待完成：DoEvents 让 Excel 界面保持响应
    ' 防回归：WinHttpRequest 无 ReadyState 属性，轮询必须用 WaitForResponse(0)（曾 438）
    Dim startT As Double
    startT = Timer
    ' WaitForResponse(0)：非阻塞轮询（WinHttp 无 ReadyState 属性，社区验证的异步轮询方式）
    Do While Not http.WaitForResponse(0)
        DoEvents
        If Timer - startT > REQUEST_TIMEOUT_MS / 1000 Then
            On Error Resume Next
            http.Abort
            On Error GoTo ErrHandler
            LastError = "HTTP 超时（" & REQUEST_TIMEOUT_MS / 1000 & "s）"
            Exit Function
        End If
    Loop
    If http.Status = 401 Then LastError = "401": Exit Function
    If http.Status < 200 Or http.Status >= 300 Then
        LastError = "HTTP " & http.Status & "：" & Left(http.ResponseText, 200)
        Exit Function
    End If
    Dim stream As Object
    Set stream = CreateObject("ADODB.Stream")
    stream.Type = 1
    stream.Open
    stream.Write http.ResponseBody
    stream.SaveToFile savePath, 2
    stream.Close
    ApiExport = savePath
    Exit Function
ErrHandler:
    LastError = "导出失败：" & Err.Description
    ApiExport = ""
End Function

' ---- JSON 字符串转义（写请求体用） ----
Public Function JsonEscape(ByVal s As String) As String
    If Len(s) = 0 Then
        JsonEscape = ""
        Exit Function
    End If
    JsonEscape = Replace(Replace(Replace(Replace(Replace(s, "\", "\\"), """", "\"""), vbCrLf, "\n"), vbCr, "\r"), vbLf, "\n")
End Function

' ---- 高性能：一次正则解析整个 JSON 对象为字典（替代逐字段 35 次正则） ----
Public Function JsonParseObject(ByVal objText As String) As Object
    ' 返回 Scripting.Dictionary：key -> 原始值文本（null 返回空串）
    Set JsonParseObject = Nothing
    On Error GoTo ErrHandler
    Dim dict As Object
    Set dict = CreateObject("Scripting.Dictionary")
    Dim re As Object, m As Object, i As Long
    ' 复用正则对象（首次创建，之后直接使用，避免 2000+ 次 CreateObject）
    If jsonRe Is Nothing Then
        Set jsonRe = CreateObject("VBScript.RegExp")
        jsonRe.Global = True
        ' 匹配所有 "key":value 对（value: 字符串/数字/布尔/null）
        jsonRe.Pattern = JQ & "([^" & JQ & "]+)" & JQ & "\s*:\s*(" & JQ & "([^" & JQ & "\\]|\\.)*" & JQ & "|[0-9.\-+eE]+|true|false|null)"
    End If
    Set re = jsonRe
    Set m = re.Execute(objText)
    For i = 0 To m.Count - 1
        Dim key As String, val As String
        key = m(i).SubMatches(0)
        val = m(i).SubMatches(1)
        ' null -> 空串
        If LCase(val) = "null" Then val = ""
        ' 字符串去引号 + 转义还原
        If Len(val) >= 2 And Left(val, 1) = JQ And Right(val, 1) = JQ Then
            val = Mid(val, 2, Len(val) - 2)
            val = Replace(val, "\""", JQ)
            val = Replace(val, "\\", "\")
        End If
        If Not dict.Exists(key) Then dict.Add key, val Else dict(key) = val
    Next i
    Set JsonParseObject = dict
    Exit Function
ErrHandler:
    Set JsonParseObject = Nothing
End Function

' ---- 工具：从对象文本按字段取字符串/数值（按钮宏写 Excel 用） ----

Public Function ObjStr(ByVal objText As String, ByVal key As String) As String
    ObjStr = JsonGetString(objText, key)
End Function
Public Function ObjNum(ByVal objText As String, ByVal key As String) As Double
    Dim v As String
    v = JsonGetRaw(objText, key)
    If Len(v) = 0 Or LCase(v) = "null" Then
        ObjNum = 0
    Else
        On Error Resume Next
        ObjNum = CDbl(v)
        On Error GoTo 0
    End If
End Function
Public Function ObjBool(ByVal objText As String, ByVal key As String) As Boolean
    ObjBool = (LCase(JsonGetRaw(objText, key)) = "true")
End Function
