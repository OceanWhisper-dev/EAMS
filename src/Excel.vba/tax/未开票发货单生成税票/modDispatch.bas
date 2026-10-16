' ================================================================
' modDispatch.bas — 未开票发货单按钮宏改造（方案 A）
' 说明：改造原「刷新数据」「生成」按钮宏，数据源从直连 U8 改为调 EAMS API。
' 依赖：modApi（HttpRequest/JSON 解析/API 封装）、modLogin（EnsureLogin）
' 勾选表约定：sheet 名「勾选表」；首行为表头；idlsid 在隐藏列（列索引见常量）。
' ================================================================
Option Explicit

' ---- 勾选表列索引（与模板 20260821 表头逐列核对一致，36 列） ----
' 注意：真实表头列序 = 旧模板 SQL 输出顺序（taxAutoid,cdlcode,ddate,ccuscode,
'       ccusname,cwhName,cinvcode,cinvname,cinvstd,iquantity,cComUnitName,
'       iTaxUnitPrice,isum,dlsMemo,cVerifier,ccusperson,dlssocode,cMaker,
'       cPersonName,cMemo,cinvccode,itaxrate,idlsid,cInvCCode,cInvcName,
'       goodsTaxCode,customerCategoryName,customerName,taxpayerID,shortCode,
'       address,phone,bankName,bankAccountNumber,email,isDefaultAddress）
' 第 24 列「存货分类编码」= API cinvccode（LEFT JOIN gtc ON gtc.cInvCCode=tbc.cinvccode 等值，同值）。
Private Const COL_TAXAUTOID As Long = 1     ' 发票流水号（人工录入，编辑列）
Private Const COL_CDLCODE As Long = 2        ' 发货单号
Private Const COL_DDATE As Long = 3          ' 日期
Private Const COL_CCUSCODE As Long = 4       ' 客户编码
Private Const COL_CCUSNAME As Long = 5       ' 客户名称
Private Const COL_CWHNAME As Long = 6        ' 仓库
Private Const COL_CINVCODE As Long = 7       ' 存货编码
Private Const COL_CINVNAME As Long = 8       ' 存货名称
Private Const COL_CINVSTD As Long = 9        ' 型号
Private Const COL_IQUANTITY As Long = 10     ' 数量
Private Const COL_CCOMUNIT As Long = 11      ' 单位
Private Const COL_ITAXPRICE As Long = 12     ' 单价
Private Const COL_ISUM As Long = 13          ' 金额
Private Const COL_DLSMEMO As Long = 14       ' 表体备注
Private Const COL_CVERIFIER As Long = 15     ' 审核人
Private Const COL_CCUSPERSON As Long = 16    ' 联系人
Private Const COL_DLSSOCODE As Long = 17     ' 订单号
Private Const COL_CMAKER As Long = 18        ' 制单人
Private Const COL_CPERSONNAME As Long = 19   ' 客户经理
Private Const COL_CMEMO As Long = 20         ' 备注（主表；备注标志如"上午送/款到送"）
Private Const COL_CINVCCode As Long = 21     ' 存货分类编码0
Private Const COL_ITAXRATE As Long = 22      ' 税率
Private Const COL_IDLSLID As Long = 23       ' idlsid（隐藏，回传批次用）
Private Const COL_CINVCCode2 As Long = 24    ' 存货分类编码（= cinvccode 同值）
Private Const COL_CINVCNAME As Long = 25     ' 存货分类名称
Private Const COL_GOODSTAXCODE As Long = 26  ' 税收分类编码
Private Const COL_CUSTOMERCAT As Long = 27   ' 客户分类
Private Const COL_CUSTOMERNAME As Long = 28  ' 客户名称（开票信息）
Private Const COL_TAXPAYERID As Long = 29    ' 纳税人识别号
Private Const COL_SHORTCODE As Long = 30     ' 简码
Private Const COL_ADDRESS As Long = 31       ' 地址
Private Const COL_PHONE As Long = 32         ' 电话
Private Const COL_BANKNAME As Long = 33      ' 开户银行
Private Const COL_BANKACC As Long = 34       ' 银行账号
Private Const COL_EMAIL As Long = 35         ' 邮箱
Private Const COL_ISDEFAULT As Long = 36     ' 默认地址

' ---- 配置单元格（放在「按钮_dflTax」sheet 或隐藏配置区） ----
Private Const CFG_API_URL As String = "apiUrl"        ' 如 http://192.168.101.32:8080/api
Private Const CFG_TEMPLATE_ID As String = "templateId" ' EAMS 生效模板版本 ID（导出用）

' ================================================================
' 一、Workbook_Open 入口（在 ThisWorkbook 中调用，或在按钮首次点击时调）
' ================================================================
Public Function InitWorkbook() As Boolean
    InitWorkbook = False
    ' 1. 读取配置
    If Not LoadConfig() Then Exit Function
    ' 2. 确保登录（免登/弹窗）
    If Not modLogin.EnsureLogin() Then
        MsgBox "未登录，无法使用。", vbExclamation
        Exit Function
    End If
    InitWorkbook = True
End Function
Private Function LoadConfig() As Boolean
    LoadConfig = False
    On Error GoTo ErrHandler
    Dim ws As Worksheet
    Set ws = ThisWorkbook.Worksheets("按钮_dflTax")
    modApi.ApiBaseUrl = Trim(CStr(ws.Range(CFG_API_URL).Value))
    If Len(modApi.ApiBaseUrl) = 0 Then
        MsgBox "请在配置单元格 [" & CFG_API_URL & "] 填写 API 地址，如 http://192.168.101.32:8080/api", vbExclamation
        Exit Function
    End If
    ' 协议前缀校验：WinHttp 要求 http:// 或 https:// 开头，缺协议会报"URL 未使用可识别的协议"
    If LCase(Left(modApi.ApiBaseUrl, 7)) <> "http://" And LCase(Left(modApi.ApiBaseUrl, 8)) <> "https://" Then
        modApi.ApiBaseUrl = "http://" & modApi.ApiBaseUrl
    End If
    ' 去除尾部斜杠，避免拼接出 //auth/login
    Do While Right(modApi.ApiBaseUrl, 1) = "/"
        modApi.ApiBaseUrl = Left(modApi.ApiBaseUrl, Len(modApi.ApiBaseUrl) - 1)
    Loop
    LoadConfig = True
    Exit Function
ErrHandler:
    MsgBox "读取配置失败（" & CFG_API_URL & "）：" & Err.Description, vbExclamation
End Function

' ---- 字典取值辅助（null/缺失 -> 空） ----
Private Function DV(ByVal d As Object, ByVal key As String) As String
    If d Is Nothing Then DV = "": Exit Function
    On Error Resume Next
    DV = CStr(d(key))
    If Err.Number <> 0 Then DV = ""
    On Error GoTo 0
End Function

Private Function NVD(ByVal d As Object, ByVal key As String) As Variant
    If d Is Nothing Then NVD = "": Exit Function
    On Error Resume Next
    Dim v As Variant
    v = d(key)
    If Err.Number <> 0 Or Len(CStr(v)) = 0 Then
        NVD = ""
    Else
        NVD = Val(CStr(v))
    End If
    On Error GoTo 0
End Function

' ================================================================
' 二、刷新数据按钮宏（替代原直连 U8 查询）
' ================================================================
Public Sub RefreshDispatch()
    If Not InitWorkbook() Then Exit Sub

    ' 取查询日期（配置区/勾选表条件区，缺省本月）
    Dim dateFrom As String, dateTo As String
    dateFrom = InputBox("开始日期（YYYY-MM-DD，留空=本月1日）", "查询范围", FirstOfMonth())
    If dateFrom = vbNullString And Len(Trim(dateFrom)) = 0 Then dateFrom = FirstOfMonth()
    dateTo = InputBox("结束日期（YYYY-MM-DD，留空=今天）", "查询范围", Format(Date, "yyyy-mm-dd"))
    If Len(Trim(dateTo)) = 0 Then dateTo = Format(Date, "yyyy-mm-dd")

    Application.ScreenUpdating = False
    Application.Calculation = xlCalculationManual
    Application.EnableEvents = False
    On Error GoTo ErrHandler

    ' [日志] 开始拉取数据
    Debug.Print Format(Now, "hh:mm:ss") & "[Refresh] 开始拉取 " & dateFrom & " 至 " & dateTo
    Application.StatusBar = "正在连接 EAMS 服务器拉取未开票发货单..."

    Dim rows As Collection
    Set rows = modApi.ApiQueryDispatch(dateFrom, dateTo)

    If rows Is Nothing Then
        Debug.Print Format(Now, "hh:mm:ss") & "[Refresh] rows Is Nothing, LastError=" & modApi.LastError
        If modApi.LastError = "401" Then
            Debug.Print Format(Now, "hh:mm:ss") & "[Refresh] 尝试重新登录..."
            If modLogin.EnsureLogin() Then Set rows = modApi.ApiQueryDispatch(dateFrom, dateTo)
        End If
        If rows Is Nothing Then
            MsgBox "拉取未开票发货单失败：" & modApi.LastError, vbExclamation
            Application.StatusBar = False
            Exit Sub
        End If
    End If

    ' [日志] 拉取成功
    Debug.Print Format(Now, "hh:mm:ss") & "[Refresh] 拉取成功，共 " & rows.Count & " 行"

    Dim ws As Worksheet
    Set ws = ThisWorkbook.Worksheets("勾选表")
    ClearDispatchSheet ws

    If rows.Count = 0 Then
        MsgBox "该日期范围没有未开票发货单。", vbInformation
        Application.StatusBar = False
        Exit Sub
    End If

    ' [优化] 填充前设置列格式：数量/单价/金额=常规（保留小数），发票流水号=默认（可输公式），其余=文本
    Dim fCol As Long
    For fCol = 1 To 36
        If fCol = COL_IQUANTITY Or fCol = COL_ITAXPRICE Or fCol = COL_ISUM Then
            ' 常规格式：整数显示整数、小数保留（125→125，121.2300→121.23），不再丢小数
            ws.Columns(fCol).NumberFormat = "General"
        ElseIf fCol = COL_DDATE Then
            ws.Columns(fCol).NumberFormat = "yyyy-mm-dd"
        ElseIf fCol = COL_TAXAUTOID Then
            ' 发票流水号列：默认格式（非文本），允许输入公式自动计算
            ws.Columns(fCol).NumberFormat = "General"
        Else
            ws.Columns(fCol).NumberFormat = "@"
        End If
    Next fCol

    ' [优化] 数组批量写入：内存构建二维数组，一次性写回（替代逐单元格 COM 调用）
    Dim totalRows As Long
    totalRows = rows.Count
    Dim arrData As Variant
    ReDim arrData(1 To totalRows, 1 To 36)

    Dim idx As Long, obj As Variant, t As String
    idx = 0
    Application.StatusBar = "正在解析 " & totalRows & " 条数据..."
        For Each obj In rows

        idx = idx + 1
        t = CStr(obj)
        ' [性能] 一次解析整个对象，替代 35 次正则
        Dim d As Object
        Set d = modApi.JsonParseObject(t)
        If d Is Nothing Then Set d = CreateObject("Scripting.Dictionary")
        arrData(idx, COL_CDLCODE) = DV(d, "cdlcode")
        arrData(idx, COL_DDATE) = FixDate(DV(d, "ddate"))
        arrData(idx, COL_CCUSCODE) = DV(d, "ccuscode")
        arrData(idx, COL_CCUSNAME) = DV(d, "ccusname")
        arrData(idx, COL_CWHNAME) = DV(d, "cwhName")
        arrData(idx, COL_CINVCODE) = DV(d, "cinvcode")
        arrData(idx, COL_CINVNAME) = DV(d, "cinvname")
        arrData(idx, COL_CINVSTD) = DV(d, "cinvstd")
        arrData(idx, COL_IQUANTITY) = NVD(d, "iquantity")
        arrData(idx, COL_CCOMUNIT) = DV(d, "cComUnitName")
        arrData(idx, COL_ITAXPRICE) = NVD(d, "iTaxUnitPrice")
        arrData(idx, COL_ISUM) = NVD(d, "iSum")
        arrData(idx, COL_DLSMEMO) = DV(d, "dlsMemo")
        arrData(idx, COL_CVERIFIER) = DV(d, "cVerifier")
        arrData(idx, COL_CCUSPERSON) = DV(d, "ccusperson")
        arrData(idx, COL_DLSSOCODE) = DV(d, "dlssocode")
        arrData(idx, COL_CMAKER) = DV(d, "cMaker")
        arrData(idx, COL_CPERSONNAME) = DV(d, "cPersonName")
        arrData(idx, COL_CMEMO) = DV(d, "cMemo")
        arrData(idx, COL_CINVCCode) = DV(d, "cinvccode")
        arrData(idx, COL_ITAXRATE) = NVD(d, "itaxrate")
        arrData(idx, COL_IDLSLID) = NVD(d, "idlsid")
        arrData(idx, COL_CINVCCode2) = DV(d, "cinvccode")
        arrData(idx, COL_CINVCNAME) = DV(d, "cinvcname")
        arrData(idx, COL_GOODSTAXCODE) = DV(d, "goodsTaxCode")
        arrData(idx, COL_CUSTOMERCAT) = DV(d, "customerCategoryName")
        arrData(idx, COL_CUSTOMERNAME) = DV(d, "customerName")
        arrData(idx, COL_TAXPAYERID) = DV(d, "taxpayerID")
        arrData(idx, COL_SHORTCODE) = NVD(d, "shortCode")
        arrData(idx, COL_ADDRESS) = DV(d, "address")
        arrData(idx, COL_PHONE) = DV(d, "phone")
        arrData(idx, COL_BANKNAME) = DV(d, "bankName")
        arrData(idx, COL_BANKACC) = DV(d, "bankAccountNumber")
        arrData(idx, COL_EMAIL) = DV(d, "email")
        arrData(idx, COL_ISDEFAULT) = DV(d, "isDefaultAddress")
        Set d = Nothing
        If idx Mod 100 = 0 Then
            Application.StatusBar = "已解析 " & idx & " / " & totalRows & " 条..."
            Debug.Print Format(Now, "hh:mm:ss") & "[Refresh] 已解析 " & idx & " 条"
            DoEvents   ' 保持 Excel 响应，避免 600-800 条时无响应
        End If
    Next obj

    ' [优化] 一次性写回（单次 COM 调用替代 7 万次）
    Application.StatusBar = "正在写入 Excel..."
    ws.Range(ws.Cells(2, 1), ws.Cells(1 + totalRows, 36)).Value = arrData

    ' 设置行高列宽（仅首行表头 + 常用列）
    ws.Rows("1:1").RowHeight = 25.8
    ws.Columns("A:A").ColumnWidth = 7.44     ' 1
    ws.Columns("B:B").ColumnWidth = 17       ' 2
    ws.Columns("E:E").ColumnWidth = 20       ' 5
    ws.Columns("F:F").ColumnWidth = 6        ' 6
    ws.Columns("G:G").ColumnWidth = 8        ' 7
    ws.Columns("H:H").ColumnWidth = 13       ' 8
    ws.Columns("I:I").ColumnWidth = 15       ' 9
    ws.Columns("K:K").ColumnWidth = 2.5      ' 11
    ws.Columns("N:N").ColumnWidth = 5        ' 14
    ws.Columns("O:O").ColumnWidth = 4        ' 15
    ws.Columns("P:P").ColumnWidth = 7        ' 16
    ws.Columns("S:S").ColumnWidth = 7        ' 19
    ws.Columns("T:T").ColumnWidth = 35       ' 20

    ' isZk 整行红字提示（仅命中行设置字体色）
    idx = 0
    For Each obj In rows
        idx = idx + 1
        If modApi.ObjBool(CStr(obj), "isZk") Then
            ws.Rows(idx + 1).Font.Color = vbRed
        End If
    Next obj

    Debug.Print Format(Now, "hh:mm:ss") & "[Refresh] 写入完成，共 " & totalRows & " 行"
    Application.StatusBar = False
    MsgBox "拉取完成，共 " & totalRows & " 行。", vbInformation
    ' 防回归：正常退出也要恢复自动计算/事件/屏幕刷新（此前仅 ErrHandler 恢复，
    ' 刷新成功后 Excel 停留在手动计算模式，勾选表公式不会自动计算）
    Application.Calculation = xlCalculationAutomatic
    Application.EnableEvents = True
    Application.ScreenUpdating = True
    Exit Sub

ErrHandler:
    Debug.Print Format(Now, "hh:mm:ss") & "[Refresh] 错误: " & Err.Description
    MsgBox "刷新失败：" & Err.Description, vbExclamation
    Application.StatusBar = False
    Application.Calculation = xlCalculationAutomatic
    Application.EnableEvents = True
    Application.ScreenUpdating = True
End Sub

' 清空勾选表数据（保留表头；保留已填流水号？默认清空重填）
Private Sub ClearDispatchSheet(ByVal ws As Worksheet)
    On Error Resume Next
    Dim lastRow As Long
    lastRow = ws.Cells(ws.Rows.Count, COL_CDLCODE).End(xlUp).Row
    If lastRow > 1 Then
        ws.Range(ws.Cells(2, 1), ws.Cells(lastRow, 36)).ClearContents
    End If
    On Error GoTo 0
End Sub

' ================================================================
' 三、生成按钮宏（替代原直写 U8 中间表 + 调 SP）
' ================================================================
Public Sub GenerateInvoices()
    On Error GoTo ErrHandler
    If Not InitWorkbook() Then Exit Sub
    Dim ws As Worksheet
    Set ws = ThisWorkbook.Worksheets("勾选表")

    ' 1. 组装勾选行（填了流水号的行）
    Dim items As Collection
    Set items = New Collection
    Dim lastRow As Long, r As Long
    lastRow = ws.Cells(ws.Rows.Count, COL_CDLCODE).End(xlUp).Row
    If lastRow < 2 Then
        MsgBox "勾选表没有数据，请先刷新。", vbExclamation
        Exit Sub
    End If
    Dim checkedCount As Long
    checkedCount = 0
    For r = 2 To lastRow
        Dim taxAutoid As String
        taxAutoid = Trim(CStr(ws.Cells(r, COL_TAXAUTOID).Value))
        If Len(taxAutoid) > 0 Then
            items.Add BuildItemJson(ws, r, taxAutoid)
            checkedCount = checkedCount + 1
        End If
    Next r
    If checkedCount = 0 Then
        MsgBox "请至少为一行录入发票流水号（有流水号的行即勾选行）", vbExclamation
        Exit Sub
    End If

    ' 2. 组装 items JSON
    Dim itemsJson As String
    itemsJson = "["
    Dim i As Long
    For i = 1 To items.Count
        If i > 1 Then itemsJson = itemsJson & ","
        itemsJson = itemsJson & items(i)
    Next i
    itemsJson = itemsJson & "]"

    ' 3. 建批次 + 生成
    Dim dateFrom As String, dateTo As String
    dateFrom = FirstOfMonth()
    dateTo = Format(Date, "yyyy-mm-dd")
    Dim batchId As Long
    ' 进度提示：建批次/生成均为后端同步长调用，避免界面长时间无反馈
    ' 防回归：勿删 StatusBar/DoEvents——后端同步长调用期间，界面会显示"未响应"
    Application.StatusBar = "正在创建批次..."
    DoEvents
    batchId = modApi.ApiCreateBatch(dateFrom, dateTo, itemsJson)
    If batchId = 0 Then
        If modApi.LastError = "401" Then
            If modLogin.EnsureLogin() Then batchId = modApi.ApiCreateBatch(dateFrom, dateTo, itemsJson)
        End If
        If batchId = 0 Then
            Application.StatusBar = False
            MsgBox "创建批次失败：" & modApi.LastError, vbExclamation
            Exit Sub
        End If
    End If
    ' 进度提示：生成是主要耗时点（后端写 U8 中间表 + 调 SP + 落库）
    ' 防回归：勿删 StatusBar/DoEvents——后端同步长调用期间，界面会显示"未响应"
    Application.StatusBar = "正在生成发票数据（后端处理中，通常需数秒到数十秒）..."
    DoEvents
    If Not modApi.ApiGenerate(batchId) Then
        If modApi.LastError = "401" Then
            If modLogin.EnsureLogin() Then
                If Not modApi.ApiGenerate(batchId) Then
                    Application.StatusBar = False
                    MsgBox "生成失败：" & modApi.LastError, vbExclamation
                    Exit Sub
                End If
            End If
        Else
            Application.StatusBar = False
            MsgBox "生成失败：" & modApi.LastError, vbExclamation
            Exit Sub
        End If
    End If
    ' 生成成功，恢复状态栏提示后再弹出另存为对话框
    Application.StatusBar = False
    ' 生成成功后弹出另存为对话框，让用户选择保存位置
    ' （用户可取消，不保存文件，批次已在后端生成）
    Dim templateId As Long
    templateId = GetTemplateId()
    If templateId > 0 Then
        If Not DoExport(batchId, True) Then
            MsgBox "生成完成（批次 " & batchId & "，共 " & checkedCount & " 行），但未保存文件。", vbInformation
        End If
    Else
        MsgBox "生成完成（批次 " & batchId & "，共 " & checkedCount & " 行）。" & vbCrLf & _
               "请在配置单元格 [templateId] 填写模板版本 ID 后点击「导出」按钮下载文件。", vbInformation
    End If
    Exit Sub
ErrHandler:
    Application.StatusBar = False
    Debug.Print Format(Now, "hh:mm:ss") & "[Generate] 错误: " & Err.Description
    MsgBox "生成失败：" & Err.Description, vbExclamation
End Sub

' 组装单个批次明细 JSON（字段与 TaxBatchItem 一致）
Private Function BuildItemJson(ByVal ws As Worksheet, ByVal r As Long, ByVal taxAutoid As String) As String
    Dim o As String
    o = "{"
    ' idlsid 键也用 JQ 拼引号（原写法会拼出 \"idlsid\": 非法 JSON 键名）
    o = o & JQ & "idlsid" & JQ & ":" & NumOrNull(ws.Cells(r, COL_IDLSLID).Value) & ","   ' long 类型，JSON 数字不带引号
    o = o & JQ & "taxAutoid" & JQ & ":" & JQ & modApi.JsonEscape(taxAutoid) & JQ & ","
    o = o & JQ & "cdlcode" & JQ & ":" & JQ & modApi.JsonEscape(CStr(ws.Cells(r, COL_CDLCODE).Value)) & JQ & ","
    o = o & JQ & "ddate" & JQ & ":" & JQ & FormatDate(ws.Cells(r, COL_DDATE).Value) & JQ & ","
    o = o & JQ & "ccuscode" & JQ & ":" & JQ & modApi.JsonEscape(CStr(ws.Cells(r, COL_CCUSCODE).Value)) & JQ & ","
    o = o & JQ & "ccusname" & JQ & ":" & JQ & modApi.JsonEscape(CStr(ws.Cells(r, COL_CCUSNAME).Value)) & JQ & ","
    o = o & JQ & "cinvcode" & JQ & ":" & JQ & modApi.JsonEscape(CStr(ws.Cells(r, COL_CINVCODE).Value)) & JQ & ","
    o = o & JQ & "cinvname" & JQ & ":" & JQ & modApi.JsonEscape(CStr(ws.Cells(r, COL_CINVNAME).Value)) & JQ & ","
    o = o & JQ & "cinvstd" & JQ & ":" & JQ & modApi.JsonEscape(CStr(ws.Cells(r, COL_CINVSTD).Value)) & JQ & ","
    o = o & JQ & "quantity" & JQ & ":" & NumOrNull(ws.Cells(r, COL_IQUANTITY).Value) & ","
    o = o & JQ & "unitPrice" & JQ & ":" & NumOrNull(ws.Cells(r, COL_ITAXPRICE).Value) & ","
    o = o & JQ & "sum" & JQ & ":" & NumOrNull(ws.Cells(r, COL_ISUM).Value) & ","
    o = o & JQ & "taxRate" & JQ & ":" & NumOrNull(ws.Cells(r, COL_ITAXRATE).Value) & ","
    o = o & JQ & "cinvccode" & JQ & ":" & JQ & modApi.JsonEscape(CStr(ws.Cells(r, COL_CINVCCode).Value)) & JQ & ","
    o = o & JQ & "memo" & JQ & ":" & JQ & modApi.JsonEscape(CStr(ws.Cells(r, COL_DLSMEMO).Value)) & JQ
    o = o & "}"
    BuildItemJson = o
End Function

' ================================================================
' 四、导出按钮宏（可选；调 API 下载 xlsx）
' ================================================================
Public Sub ExportInvoices()
    If Not InitWorkbook() Then Exit Sub
    Dim batchId As Long
    Dim sBatch As String
    sBatch = InputBox("请输入批次 ID", "导出开票模板", "")
    If Len(Trim(sBatch)) = 0 Then Exit Sub
    If Not IsNumeric(sBatch) Then
        MsgBox "批次 ID 必须是数字", vbExclamation
        Exit Sub
    End If
    batchId = CLng(Trim(sBatch))
    If batchId <= 0 Then Exit Sub
    DoExport batchId, False
End Sub

' ================================================================
' 五、工具函数
' ================================================================
' 弹出另存为对话框，调用 ApiExport 下载开票模板
' suppressMsg = True 时：导出失败才弹窗，成功不弹（调用方可能有自己的消息）
Private Function DoExport(ByVal batchId As Long, Optional ByVal suppressMsg As Boolean = False) As Boolean
    DoExport = False
    Dim templateId As Long
    templateId = GetTemplateId()
    If templateId <= 0 Then
        If Not suppressMsg Then
            MsgBox "请在配置单元格 [" & CFG_TEMPLATE_ID & "] 填写模板版本 ID", vbExclamation
        End If
        Exit Function
    End If
    
    Dim savePath As Variant
    savePath = Application.GetSaveAsFilename( _
        InitialFileName:="开票模板.xlsx", _
        FileFilter:="Excel 文件 (*.xlsx),*.xlsx", _
        Title:="保存开票模板")
    ' 用户取消 → GetSaveAsFilename 返回 False（布尔）
    If VarType(savePath) = vbBoolean Then Exit Function
    If VarType(savePath) <> vbString Then Exit Function
    If Len(Trim(CStr(savePath))) = 0 Then Exit Function
    
    Dim f As String
    f = modApi.ApiExport(batchId, templateId, CStr(savePath))
    If Len(f) = 0 Then
        If modApi.LastError = "401" Then
            If modLogin.EnsureLogin() Then f = modApi.ApiExport(batchId, templateId, CStr(savePath))
        End If
        If Len(f) = 0 Then
            MsgBox "导出失败：" & modApi.LastError, vbExclamation
            Exit Function
        End If
    End If
    If Not suppressMsg Then
        MsgBox "已导出：" & f, vbInformation
    End If
    DoExport = True
End Function

Private Function FirstOfMonth() As String
    FirstOfMonth = Format(DateSerial(Year(Date), Month(Date), 1), "yyyy-mm-dd")
End Function
Private Function FixDate(ByVal s As String) As Variant
    ' API ddate 形如 "2026-08-20T09:20:16+08:00" → Excel 日期（显式构造，避免区域设置影响）
    If Len(s) >= 10 Then
        Dim y As Integer, m As Integer, d As Integer
        y = CInt(Mid(s, 1, 4))
        m = CInt(Mid(s, 6, 2))
        d = CInt(Mid(s, 9, 2))
        FixDate = DateSerial(y, m, d)
    Else
        FixDate = Null
    End If
End Function
Private Function FormatDate(ByVal v As Variant) As String
    If IsDate(v) Then
        FormatDate = Format(v, "yyyy-mm-dd")
    Else
        FormatDate = ""
    End If
End Function
Private Function NumOrNull(ByVal v As Variant) As String
    If IsNumeric(v) Then
        NumOrNull = CStr(CDbl(v))
    Else
        NumOrNull = "null"
    End If
End Function
Private Function GetTemplateId() As Long
    On Error Resume Next
    GetTemplateId = CLng(ThisWorkbook.Worksheets("按钮_dflTax").Range(CFG_TEMPLATE_ID).Value)
    On Error GoTo 0
End Function
